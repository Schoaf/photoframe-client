import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/frame_crop.dart';
import '../models/photos.dart';
import '../services/diagnostic_log.dart';
import 'account.dart';

/// A photo on its way into an album. Its copy stays in the app until it's
/// there, so a failed upload can be tried again later.
class QueuedPhoto {
  const QueuedPhoto({
    required this.id,
    required this.path,
    required this.name,
    required this.crop,
    required this.album,
    this.failedStep,
    this.error,
    this.progress,
  });

  final String id;

  /// The app's own copy.
  final String path;
  final String name;
  final FrameCrop crop;
  final PhotoAlbum album;

  /// Where and why the last try failed, in words.
  final String? failedStep;
  final String? error;

  /// 0..1 while uploading, null otherwise - not saved.
  final double? progress;

  bool get isUploading => progress != null;
  bool get hasFailed => error != null;

  QueuedPhoto copyWith({
    String? failedStep,
    String? error,
    double? progress,
    bool isCleared = false,
  }) => QueuedPhoto(
    id: id,
    path: path,
    name: name,
    crop: crop,
    album: album,
    failedStep: isCleared ? null : failedStep ?? this.failedStep,
    error: isCleared ? null : error ?? this.error,
    progress: progress,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'path': path,
    'name': name,
    'crop': crop.marker,
    'album': {
      'id': album.id,
      'name': album.name,
      'passphrase': album.passphrase,
    },
    'failedStep': failedStep,
    'error': error,
  };

  factory QueuedPhoto.fromJson(Map<String, dynamic> json) => QueuedPhoto(
    id: json['id'] as String,
    path: json['path'] as String,
    name: json['name'] as String,
    crop: FrameCrop.parse(json['crop'] as String?) ?? const FrameCrop.whole(),
    album: PhotoAlbum.fromJson(json['album'] as Map<String, dynamic>),
    failedStep: json['failedStep'] as String?,
    error: json['error'] as String?,
  );
}

/// What a failed step is called and how its error reads - in the user's
/// language, from the screen that starts the upload.
typedef UploadTexts = ({
  String upload,
  String addToAlbum,
  String saveCrop,
  String Function(Object error) describe,
});

class UploadQueueNotifier extends AsyncNotifier<List<QueuedPhoto>> {
  static const _folderName = 'upload_queue';
  static const _listName = 'queue.json';

  Directory? _folder;
  bool _isRunning = false;
  Future<void> _saving = Future.value();

  Future<Directory> _directory() async => _folder ??= await Directory(
    '${(await getApplicationSupportDirectory()).path}/$_folderName',
  ).create(recursive: true);

  @override
  Future<List<QueuedPhoto>> build() async {
    final file = File('${(await _directory()).path}/$_listName');
    if (!await file.exists()) return const [];
    try {
      final list = jsonDecode(await file.readAsString()) as List;
      return [
        for (final entry in list.cast<Map<String, dynamic>>())
          QueuedPhoto.fromJson(entry),
      ].where((photo) => File(photo.path).existsSync()).toList();
    } on Exception catch (error, stackTrace) {
      DiagnosticLog.instance.error('upload queue', error, stackTrace);
      return const [];
    }
  }

  List<QueuedPhoto> get _photos => state.value ?? const [];

  void _set(List<QueuedPhoto> photos) {
    state = AsyncData(photos);
    final json = jsonEncode([for (final photo in photos) photo.toJson()]);
    _saving = _saving.then((_) async {
      final file = File('${(await _directory()).path}/$_listName');
      await file.writeAsString(json, flush: true);
    });
  }

  void _update(String id, QueuedPhoto Function(QueuedPhoto) change) => _set([
    for (final photo in _photos) photo.id == id ? change(photo) : photo,
  ]);

  /// Copies [files] into the queue for [album]; their ids in order.
  Future<List<String>> add(
    List<(XFile, FrameCrop)> files,
    PhotoAlbum album,
  ) async {
    await future;
    final directory = await _directory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final added = <QueuedPhoto>[];
    for (final (index, (file, crop)) in files.indexed) {
      final id = '${stamp}_$index';
      final path = '${directory.path}/$id';
      await file.saveTo(path);
      added.add(
        QueuedPhoto(
          id: id,
          path: path,
          name: file.name,
          crop: crop,
          album: album,
        ),
      );
    }
    _set([..._photos, ...added]);
    return [for (final photo in added) photo.id];
  }

  /// Uploads the photos with [ids] (all when null) one after another; done
  /// ones leave the queue, failed ones stay with their error.
  Future<void> upload(UploadTexts texts, {Iterable<String>? ids}) async {
    final client = ref.read(clientProvider);
    if (client == null || _isRunning) return;
    _isRunning = true;
    try {
      final wanted = ids?.toSet();
      final todo = [
        for (final photo in await future)
          if (wanted == null || wanted.contains(photo.id)) photo.id,
      ];
      for (final id in todo) {
        final photo = _photos.where((photo) => photo.id == id).firstOrNull;
        if (photo == null) continue;
        _update(id, (photo) => photo.copyWith(progress: 0, isCleared: true));
        var step = texts.upload;
        try {
          final photoId = await client.upload(
            await File(photo.path).readAsBytes(),
            photo.name,
            onProgress: (share) =>
                _update(id, (photo) => photo.copyWith(progress: share)),
          );
          step = texts.addToAlbum;
          await client.addToAlbum(photo.album, [photoId]);
          step = texts.saveCrop;
          await client.setDescription(photoId, photo.crop.writeInto(null));
          await _delete(photo);
        } catch (error, stackTrace) {
          // Anything - a photo must never stay "uploading".
          DiagnosticLog.instance.error('upload: $step', error, stackTrace);
          _update(
            id,
            (photo) =>
                photo.copyWith(failedStep: step, error: texts.describe(error)),
          );
        }
      }
    } finally {
      _isRunning = false;
      ref.invalidate(albumPhotosProvider);
    }
  }

  /// Takes a photo out of the queue without uploading it.
  Future<void> remove(String id) async {
    final photo = _photos.where((photo) => photo.id == id).firstOrNull;
    if (photo != null && !photo.isUploading) await _delete(photo);
  }

  Future<void> _delete(QueuedPhoto photo) async {
    _set([
      for (final other in _photos)
        if (other.id != photo.id) other,
    ]);
    try {
      await File(photo.path).delete();
    } on FileSystemException {
      // Gone already.
    }
  }
}

final uploadQueueProvider =
    AsyncNotifierProvider<UploadQueueNotifier, List<QueuedPhoto>>(
      UploadQueueNotifier.new,
    );
