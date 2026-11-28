import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photoframe_client/models/frame_crop.dart';
import 'package:photoframe_client/widgets/frame_crop_editor.dart';

void main() {
  const window = Size(320, 200);

  test('the photo covers the window', () {
    expect(coverSize(const Size(4000, 3000), window), const Size(320, 240));
    expect(
      coverSize(const Size(3000, 4000), window),
      const Size(320, 320 * 4 / 3),
    );
  });

  test('a crop survives the round trip through the transform', () {
    final cover = coverSize(const Size(3000, 4000), window);
    for (final crop in [
      FrameCrop.initial(3000, 4000),
      const FrameCrop(
        Rect.fromLTRB(0.25, 0.3, 0.75, 0.3 + 0.5 * 3000 / 4000 * 10 / 16),
      ),
    ]) {
      final back = cropFor(transformFor(crop, cover, window), cover, window);
      expect(back.rect.left, closeTo(crop.rect.left, 1e-6));
      expect(back.rect.top, closeTo(crop.rect.top, 1e-6));
      expect(back.rect.right, closeTo(crop.rect.right, 1e-6));
      expect(back.rect.bottom, closeTo(crop.rect.bottom, 1e-6));
    }
  });
}
