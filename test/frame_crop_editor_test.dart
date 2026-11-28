import 'package:flutter/widgets.dart';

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

  test('zooms out at most to the whole photo, kept in the middle', () {
    final cover = coverSize(const Size(3000, 4000), window);
    final min = minScaleFor(cover, window);
    expect(cover.height * min, closeTo(window.height, 1e-9));
    // Fully out and dragged aside: back in the middle.
    final moved = Matrix4.translationValues(5, 40, 0)
      ..multiply(Matrix4.diagonal3Values(min, min, min));
    final crop = cropFor(clampTransform(moved, cover, window), cover, window);
    expect(crop.rect.top, closeTo(0, 1e-9));
    expect(crop.rect.bottom, closeTo(1, 1e-9));
    expect((crop.rect.left + crop.rect.right) / 2, closeTo(0.5, 1e-9));
    expect(crop.rect.left, lessThan(0));
  });
}
