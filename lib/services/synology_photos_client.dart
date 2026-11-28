import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/photos.dart';
import 'diagnostic_log.dart';

/// Synology error codes that mean "the session is gone, log in again".
const _sessionErrorCodes = {106, 107, 119};

/// Where uploads go in the user's personal space.
const _uploadFolder = 'PhotoFrame';

class SynologyException implements Exception {
  SynologyException(this.code);

  final int code;

  /// No such user or wrong password.
  bool get isWrongPassword => code == 400;

  /// The user may not use this login - e.g. no DSM permission.
  bool get isPermissionDenied => code == 402;

  /// 2-factor sign-in required (403, 406) or failed (404).
  bool get isTwoFactorRequired => code == 403 || code == 404 || code == 406;

  /// Not allowed for this user, e.g. deleting someone else's photo.
  bool get isNotAllowed => code == 105;

  @override
  String toString() => 'Synology error $code';
}

/// Talks to Synology Photos (DSM 7) via its web API - the one the Photos
/// web UI uses. Not officially documented, so all API names live in this
/// one file.
class SynologyPhotosClient {
  SynologyPhotosClient({
    required String baseUrl,
    required this.user,
    required this.password,
    Dio? dio,
  }) : baseUrl = baseUrl.trim().replaceAll(RegExp(r'/+$'), ''),
       _dio = dio ?? Dio() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.extra[_startedKey] = DateTime.now();
          handler.next(options);
        },
        onResponse: (response, handler) {
          DiagnosticLog.instance.request(
            response.requestOptions,
            response: response,
            duration: _durationOf(response.requestOptions),
          );
          handler.next(response);
        },
        onError: (error, handler) {
          DiagnosticLog.instance.request(
            error.requestOptions,
            response: error.response,
            error: error,
            duration: _durationOf(error.requestOptions),
          );
          handler.next(error);
        },
      ),
    );
  }

  static const _startedKey = 'started';

  static Duration? _durationOf(RequestOptions options) =>
      switch (options.extra[_startedKey]) {
        final DateTime started => DateTime.now().difference(started),
        _ => null,
      };

  /// e.g. `https://nas.example.com:5001`
  final String baseUrl;
  final String user;
  final String password;
  final Dio _dio;
  String? _sid;

  String get _endpoint => '$baseUrl/webapi/entry.cgi';

  Future<void> login() async {
    final data = await _call({
      'api': 'SYNO.API.Auth',
      'version': '6',
      'method': 'login',
      'account': user,
      'passwd': password,
      // "webui" only needs the DSM permission; other session names fail
      // with 402 for users that aren't admins.
      'session': 'webui',
      'format': 'sid',
    }, isAuthenticated: false);
    _sid = data['sid'] as String;
  }

  /// The user's own albums and the ones shared with them.
  Future<List<PhotoAlbum>> listAlbums() async {
    final albums = <PhotoAlbum>[];
    await _paginate({
      'api': 'SYNO.Foto.Browse.Album',
      'version': '2',
      'method': 'list',
    }, (json) => albums.add(PhotoAlbum.fromJson({...json, 'passphrase': ''})));
    await _paginate({
      'api': 'SYNO.Foto.Sharing.Misc',
      'version': '1',
      'method': 'list_shared_with_me_album',
    }, (json) => albums.add(PhotoAlbum.fromJson(json)));
    return albums;
  }

  /// Newest first, as one wants to see what was just added.
  Future<List<AlbumPhoto>> listPhotos(PhotoAlbum album) async {
    final photos = <AlbumPhoto>[];
    await _paginate({
      'api': 'SYNO.Foto.Browse.Item',
      'version': '1',
      'method': 'list',
      ..._albumParams(album, idName: 'album_id'),
      'sort_by': 'takentime',
      'sort_direction': 'desc',
      'additional': jsonEncode([
        'thumbnail',
        'resolution',
        'orientation',
        'description',
      ]),
    }, (json) => photos.add(AlbumPhoto.fromJson(json)));
    return photos;
  }

  /// `sm` for the grid, `xl` (~1280 px) for the crop editor.
  String thumbnailUrl(
    AlbumPhoto photo, {
    required String size,
    PhotoAlbum? album,
  }) => Uri.parse(_endpoint)
      .replace(
        queryParameters: {
          'api': 'SYNO.Foto.Thumbnail',
          'version': '2',
          'method': 'get',
          'mode': 'download',
          'id': '${photo.unitId}',
          'type': 'unit',
          'size': size,
          'cache_key': photo.cacheKey,
          if (album != null && album.isShared) 'passphrase': album.passphrase,
          '_sid': ?_sid,
        },
      )
      .toString();

  /// Uploads [bytes] as [filename] into the user's personal space; the id
  /// of the new photo (or of the same one uploaded before).
  Future<int> upload(
    Uint8List bytes,
    String filename, {
    void Function(double share)? onProgress,
  }) async {
    if (_sid == null) await login();
    Future<int> send() async {
      final form = FormData.fromMap({
        'api': 'SYNO.Foto.Upload.Item',
        'version': '1',
        'method': 'upload',
        'name': jsonEncode(filename),
        'duplicate': jsonEncode('ignore'),
        'folder': jsonEncode([_uploadFolder]),
        '_sid': _sid,
        // Last: the NAS reads the fields before the file.
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final response = await _dio.post<dynamic>(
        _endpoint,
        // Also in the URL, as the Photos web UI sends them.
        queryParameters: {
          'api': 'SYNO.Foto.Upload.Item',
          'version': '1',
          'method': 'upload',
          '_sid': _sid,
        },
        data: form,
        onSendProgress: onProgress == null
            ? null
            : (sent, total) => onProgress(total <= 0 ? 0 : sent / total),
      );
      final data = _unwrap(response.data, 'SYNO.Foto.Upload.Item upload');
      final id = data['id'];
      if (id is! int) throw SynologyException(-1);
      return id;
    }

    try {
      return await send();
    } on SynologyException catch (e) {
      if (!_sessionErrorCodes.contains(e.code)) rethrow;
      await login();
      return send();
    }
  }

  Future<void> addToAlbum(PhotoAlbum album, List<int> photoIds) => _call({
    'api': 'SYNO.Foto.Browse.NormalAlbum',
    'version': '1',
    'method': 'add_item',
    ..._albumParams(album, idName: 'id'),
    'item': jsonEncode(photoIds),
  });

  Future<void> removeFromAlbum(PhotoAlbum album, List<int> photoIds) => _call({
    'api': 'SYNO.Foto.Browse.NormalAlbum',
    'version': '1',
    'method': 'remove_item',
    ..._albumParams(album, idName: 'id'),
    'item': jsonEncode(photoIds),
  });

  Future<void> setDescription(int photoId, String description) => _call({
    'api': 'SYNO.Foto.Browse.Item',
    'version': '1',
    'method': 'set',
    'id': jsonEncode([photoId]),
    'description': jsonEncode(description),
  });

  Future<void> logout() async {
    if (_sid == null) return;
    try {
      await _request({
        'api': 'SYNO.API.Auth',
        'version': '6',
        'method': 'logout',
      }, isAuthenticated: true);
    } on Exception {
      // Gone anyway.
    }
    _sid = null;
  }

  /// A shared album is only reachable through its passphrase.
  Map<String, String> _albumParams(
    PhotoAlbum album, {
    required String idName,
  }) => album.isShared
      ? {'passphrase': album.passphrase}
      : {idName: '${album.id}'};

  Future<void> _paginate(
    Map<String, String> params,
    void Function(Map<String, dynamic>) onEntry,
  ) async {
    const limit = 500;
    for (var offset = 0; ; offset += limit) {
      final data = await _call({
        ...params,
        'offset': '$offset',
        'limit': '$limit',
      });
      final list = (data['list'] as List).cast<Map<String, dynamic>>();
      list.forEach(onEntry);
      if (list.length < limit) return;
    }
  }

  Future<Map<String, dynamic>> _call(
    Map<String, String> params, {
    bool isAuthenticated = true,
  }) async {
    if (isAuthenticated && _sid == null) await login();
    try {
      return await _request(params, isAuthenticated: isAuthenticated);
    } on SynologyException catch (e) {
      if (!isAuthenticated || !_sessionErrorCodes.contains(e.code)) rethrow;
      await login();
      return _request(params, isAuthenticated: true);
    }
  }

  Future<Map<String, dynamic>> _request(
    Map<String, String> params, {
    required bool isAuthenticated,
  }) async {
    final response = await _dio.get<dynamic>(
      _endpoint,
      queryParameters: {...params, if (isAuthenticated) '_sid': _sid},
    );
    return _unwrap(response.data, '${params['api']} ${params['method']}');
  }

  /// [call] names the API and method for the diagnostic log.
  Map<String, dynamic> _unwrap(Object? data, String call) {
    final body = data is String
        ? jsonDecode(data) as Map<String, dynamic>
        : data as Map<String, dynamic>;
    if (body['success'] != true) {
      final error = body['error'] as Map<String, dynamic>? ?? const {};
      final code = error['code'] as int? ?? -1;
      DiagnosticLog.instance.info('$call: Synology error $code');
      throw SynologyException(code);
    }
    // Calls that only do something answer without data (or `[]`).
    final result = body['data'];
    return result is Map<String, dynamic> ? result : const {};
  }
}
