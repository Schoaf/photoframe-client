import 'dart:math' as math;
import 'dart:ui';

/// The frame's panel: 1920 x 1200.
const frameAspect = 16 / 10;

/// How the frame shows a photo: a 16:10 part of it ([rect], fractions of
/// the photo as shown, i.e. upright) or the whole photo ([isWhole]).
/// Zoomed out further than the photo covers, [rect] reaches past 0 or 1 -
/// the frame fills that with a blurred copy of the photo.
/// Kept in the photo's description on the NAS, so PhotoFrame reads it
/// without anything else on the NAS.
class FrameCrop {
  const FrameCrop(this.rect) : isWhole = false;

  const FrameCrop.whole()
    : rect = const Rect.fromLTRB(0, 0, 1, 1),
      isWhole = true;

  /// The largest 16:10 part of a [width] x [height] photo. Upright photos
  /// keep more of the top, where the faces usually are.
  factory FrameCrop.initial(double width, double height) {
    final aspect = width / height;
    if (aspect >= frameAspect) {
      final share = frameAspect / aspect;
      final left = (1 - share) / 2;
      return FrameCrop(Rect.fromLTRB(left, 0, left + share, 1));
    }
    final share = aspect / frameAspect;
    final top = ((1 - share) * 0.35).clamp(0.0, 1 - share);
    return FrameCrop(Rect.fromLTRB(0, top, 1, top + share));
  }

  /// The largest 16:10 part, moved so the [faces] (fractions of the
  /// photo) are in it - horizontally in the middle, a bit above the middle
  /// vertically. Zoomed out past the photo when they don't fit otherwise.
  factory FrameCrop.aroundFaces(double width, double height, List<Rect> faces) {
    final plain = FrameCrop.initial(width, height);
    if (faces.isEmpty) return plain;
    final union = faces.reduce((a, b) => a.expandToInclude(b));
    // In units of the photo's height, so x and y measure alike.
    final aspect = width / height;
    final zoomOut = [
      1.0,
      union.width * aspect * 1.3 / (plain.rect.width * aspect),
      union.height * 1.5 / plain.rect.height,
    ].reduce(math.max);
    final cropWidth = plain.rect.width * aspect * zoomOut;
    final cropHeight = plain.rect.height * zoomOut;
    double place(double start, double size, double photo) =>
        size <= photo ? start.clamp(0.0, photo - size) : (photo - size) / 2;
    final left = place(
      union.center.dx * aspect - cropWidth / 2,
      cropWidth,
      aspect,
    );
    final top = place(union.center.dy - cropHeight * 0.4, cropHeight, 1);
    return FrameCrop(
      Rect.fromLTWH(left / aspect, top, cropWidth / aspect, cropHeight),
    );
  }

  final Rect rect;
  final bool isWhole;

  static final _marker = RegExp(
    r'\[rahmen(?: ganz| (-?[\d.]+) (-?[\d.]+) (-?[\d.]+) (-?[\d.]+))\]',
  );

  /// The crop in [description], or null when it has none.
  static FrameCrop? parse(String? description) {
    final match = _marker.firstMatch(description ?? '');
    if (match == null) return null;
    if (match.group(1) == null) return const FrameCrop.whole();
    final values = [
      for (var i = 1; i <= 4; i++) double.tryParse(match.group(i)!),
    ];
    if (values.contains(null)) return null;
    final [left!, top!, right!, bottom!] = values;
    // Some of the photo must be in it.
    if (left >= 1 || top >= 1 || right <= 0 || bottom <= 0) return null;
    if (left >= right || top >= bottom) return null;
    return FrameCrop(Rect.fromLTRB(left, top, right, bottom));
  }

  /// [description] with this crop in place of an old one; what else it
  /// says stays.
  String writeInto(String? description) {
    final rest = (description ?? '').replaceAll(_marker, '').trim();
    return rest.isEmpty ? marker : '$rest\n$marker';
  }

  String get marker {
    if (isWhole) return '[rahmen ganz]';
    String f(double value) => value.toStringAsFixed(4);
    return '[rahmen ${f(rect.left)} ${f(rect.top)} ${f(rect.right)} ${f(rect.bottom)}]';
  }

  /// Share of the photo's pixels the frame shows - for a hint when a
  /// small part of a small photo gets blurry.
  double get area => rect.width * rect.height;

  @override
  bool operator ==(Object other) =>
      other is FrameCrop && other.isWhole == isWhole && _isClose(other.rect);

  bool _isClose(Rect other) =>
      [
        rect.left - other.left,
        rect.top - other.top,
        rect.right - other.right,
        rect.bottom - other.bottom,
      ].map((d) => d.abs()).reduce(math.max) <
      0.0001;

  @override
  int get hashCode => Object.hash(isWhole, marker);

  @override
  String toString() => marker;
}
