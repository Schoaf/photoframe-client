import 'frame_crop.dart';

/// An album the user may put photos into.
class PhotoAlbum {
  const PhotoAlbum({
    required this.id,
    required this.name,
    required this.itemCount,
    this.passphrase = '',
  });

  final int id;
  final String name;
  final int itemCount;

  /// Set when someone else shared the album with the user.
  final String passphrase;

  bool get isShared => passphrase.isNotEmpty;

  factory PhotoAlbum.fromJson(Map<String, dynamic> json) => PhotoAlbum(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    itemCount: json['item_count'] as int? ?? 0,
    passphrase: json['passphrase'] as String? ?? '',
  );
}

/// One photo of the album.
class AlbumPhoto {
  const AlbumPhoto({
    required this.id,
    required this.unitId,
    required this.cacheKey,
    required this.filename,
    this.width,
    this.height,
    this.description = '',
    this.isVideo = false,
  });

  final int id;

  /// Thumbnail unit id - differs from [id] for some items.
  final int unitId;
  final String cacheKey;
  final String filename;
  final int? width;
  final int? height;
  final String description;
  final bool isVideo;

  FrameCrop? get crop => FrameCrop.parse(description);

  /// Reads one entry of `SYNO.Foto.Browse.Item list`.
  factory AlbumPhoto.fromJson(Map<String, dynamic> json) {
    final additional = json['additional'] as Map<String, dynamic>? ?? const {};
    final thumbnail =
        additional['thumbnail'] as Map<String, dynamic>? ?? const {};
    final resolution =
        additional['resolution'] as Map<String, dynamic>? ?? const {};
    return AlbumPhoto(
      id: json['id'] as int,
      unitId: thumbnail['unit_id'] as int? ?? json['id'] as int,
      cacheKey: thumbnail['cache_key'] as String? ?? '',
      filename: json['filename'] as String? ?? '',
      width: resolution['width'] as int?,
      height: resolution['height'] as int?,
      description: additional['description'] as String? ?? '',
      isVideo: json['type'] == 'video',
    );
  }

  AlbumPhoto withDescription(String description) => AlbumPhoto(
    id: id,
    unitId: unitId,
    cacheKey: cacheKey,
    filename: filename,
    width: width,
    height: height,
    description: description,
    isVideo: isVideo,
  );
}
