// Runs the client against the NAS test server (repo nas-testserver):
//   NAS_TEST_URL=http://localhost:8080 NAS_TEST_USER=demo \
//   NAS_TEST_PASSWORD=change-me flutter test test/testserver_test.dart
// Skipped without NAS_TEST_URL.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photoframe_client/models/frame_crop.dart';
import 'package:photoframe_client/services/synology_photos_client.dart';

void main() {
  final env = Platform.environment;
  final url = env['NAS_TEST_URL'];

  test('uploads into both albums and sets the crop', () async {
    final client = SynologyPhotosClient(
      baseUrl: url!,
      user: env['NAS_TEST_USER'] ?? 'demo',
      password: env['NAS_TEST_PASSWORD'] ?? 'change-me',
    );
    final albums = await client.listAlbums();
    final own = albums.firstWhere((album) => !album.isShared);
    final shared = albums.firstWhere((album) => album.isShared);
    final photos = await client.listPhotos(own);
    expect(photos, isNotEmpty);

    final original = await Dio().get<List<int>>(
      client.thumbnailUrl(photos.first, size: 'xl'),
      options: Options(responseType: ResponseType.bytes),
    );
    final id = await client.upload(
      Uint8List.fromList(original.data!),
      'client_test.jpg',
    );
    const crop = FrameCrop(Rect.fromLTRB(0.1, 0.1, 0.9, 0.6));
    for (final album in [own, shared]) {
      await client.addToAlbum(album, [id]);
      final uploaded = (await client.listPhotos(album))
          .firstWhere((photo) => photo.id == id);
      expect(uploaded.crop, isNull);
    }
    await client.setDescription(id, crop.writeInto('Test'));
    final uploaded = (await client.listPhotos(shared))
        .firstWhere((photo) => photo.id == id);
    expect(uploaded.crop, crop);
    expect(uploaded.description, startsWith('Test\n'));

    for (final album in [own, shared]) {
      await client.removeFromAlbum(album, [id]);
      expect(
        (await client.listPhotos(album)).map((photo) => photo.id),
        isNot(contains(id)),
      );
    }
    await client.logout();
  }, skip: url == null ? 'NAS_TEST_URL not set' : false);
}
