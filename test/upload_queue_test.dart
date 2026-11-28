import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photoframe_client/models/frame_crop.dart';
import 'package:photoframe_client/models/photos.dart';
import 'package:photoframe_client/state/upload_queue.dart';

void main() {
  test('a queued photo survives being saved, without its progress', () {
    const photo = QueuedPhoto(
      id: '1_0',
      path: '/queue/1_0',
      name: 'IMG_1.jpg',
      crop: FrameCrop(Rect.fromLTRB(0, 0.1, 1, 0.7)),
      album: PhotoAlbum(
        id: 0,
        name: 'FotoFrame',
        itemCount: 0,
        passphrase: 'x',
      ),
      failedStep: 'Hochladen',
      error: 'Fehler 120',
      progress: 0.5,
    );
    final back = QueuedPhoto.fromJson(photo.toJson().cast<String, dynamic>());
    expect(back.crop, photo.crop);
    expect(back.album.passphrase, 'x');
    expect(back.album.isShared, isTrue);
    expect(back.error, 'Fehler 120');
    expect(back.isUploading, isFalse);
  });

  test('starting again clears the last error', () {
    const photo = QueuedPhoto(
      id: '1_0',
      path: '/queue/1_0',
      name: 'IMG_1.jpg',
      crop: FrameCrop.whole(),
      album: PhotoAlbum(id: 3, name: 'FotoFrame', itemCount: 0),
      error: 'Fehler 120',
    );
    final again = photo.copyWith(progress: 0, isCleared: true);
    expect(again.hasFailed, isFalse);
    expect(again.isUploading, isTrue);
  });
}
