import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photoframe_client/models/frame_crop.dart';

void main() {
  test('the initial crop is the largest 16:10 part', () {
    final landscape = FrameCrop.initial(4000, 3000);
    expect(landscape.rect.left, 0);
    expect(landscape.rect.width, 1);
    expect(
      landscape.rect.height * 3000 / (landscape.rect.width * 4000),
      closeTo(10 / 16, 1e-9),
    );
    // Narrower than 16:10: keeps more of the top, like a portrait.
    expect(
      landscape.rect.top,
      closeTo((1 - landscape.rect.height) * 0.35, 1e-9),
    );

    final panorama = FrameCrop.initial(8000, 2000);
    expect(panorama.rect.height, 1);
    expect(panorama.rect.left, closeTo((1 - panorama.rect.width) / 2, 1e-9));

    final portrait = FrameCrop.initial(3000, 4000);
    expect(portrait.rect.width, 1);
    // More of the top than of the bottom.
    expect(portrait.rect.top, lessThan(1 - portrait.rect.bottom));
  });

  test('writes and reads the marker, keeping the rest of the description', () {
    const crop = FrameCrop(Rect.fromLTRB(0.1, 0.2, 0.9, 0.7));
    final description = crop.writeInto('Urlaub in Grado');
    expect(
      description,
      'Urlaub in Grado\n[rahmen 0.1000 0.2000 0.9000 0.7000]',
    );
    expect(FrameCrop.parse(description), crop);

    final whole = const FrameCrop.whole().writeInto(description);
    expect(whole, 'Urlaub in Grado\n[rahmen ganz]');
    expect(FrameCrop.parse(whole)!.isWhole, isTrue);
    expect(const FrameCrop.whole().writeInto(null), '[rahmen ganz]');
  });

  test('ignores descriptions without a valid marker', () {
    expect(FrameCrop.parse(null), isNull);
    expect(FrameCrop.parse('Urlaub'), isNull);
    expect(FrameCrop.parse('[rahmen 0.5 0.2 0.4 0.7]'), isNull);
    // Nothing of the photo in it.
    expect(FrameCrop.parse('[rahmen 1.2 0 2 1]'), isNull);
  });

  test('a zoomed out crop reaches past the photo', () {
    const crop = FrameCrop(Rect.fromLTRB(-0.3, 0, 1.3, 1));
    expect(FrameCrop.parse(crop.marker), crop);
  });

  test('without faces the part is the default', () {
    expect(
      FrameCrop.aroundFaces(4000, 3000, const []),
      FrameCrop.initial(4000, 3000),
    );
  });

  test('the part moves to a face at the side', () {
    // Landscape 4:3: the part is the full width, 10/16 * 4/3 of the height.
    const face = Rect.fromLTRB(0.45, 0.75, 0.55, 0.85);
    final crop = FrameCrop.aroundFaces(4000, 3000, const [face]);
    expect(crop.rect.left, closeTo(0, 1e-9));
    expect(crop.rect.right, closeTo(1, 1e-9));
    expect(crop.rect.bottom, closeTo(1, 1e-9));
    expect(crop.rect.contains(face.center), isTrue);
  });

  test('faces too far apart zoom out past the photo', () {
    // Portrait 3:4: the default part keeps only 3/4 * 10/16 of the height.
    final crop = FrameCrop.aroundFaces(3000, 4000, const [
      Rect.fromLTRB(0.4, 0.05, 0.6, 0.15),
      Rect.fromLTRB(0.4, 0.85, 0.6, 0.95),
    ]);
    expect(crop.rect.top, lessThan(0.05));
    expect(crop.rect.bottom, greaterThan(0.95));
    expect(crop.rect.left, lessThan(0));
    expect(crop.rect.width / crop.rect.height * 3 / 4, closeTo(1.6, 1e-9));
  });
}
