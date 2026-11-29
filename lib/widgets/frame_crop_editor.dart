import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/frame_crop.dart';

/// Shows [image] as the frame will, inside a drawn frame: a 16:10 window
/// the photo is moved and zoomed in, or the whole photo on a blurred copy of
/// itself.
class FrameCropEditor extends StatefulWidget {
  const FrameCropEditor({
    super.key,
    required this.image,
    required this.crop,
    required this.onChanged,
    this.faces = const [],
  });

  final ImageProvider image;

  /// Faces found on the photo, in units of its width and height - framed,
  /// so one sees they were found.
  final List<Rect> faces;

  /// null until the photo's size is known - then [onChanged] gets the
  /// initial crop.
  final FrameCrop? crop;
  final ValueChanged<FrameCrop> onChanged;

  @override
  State<FrameCropEditor> createState() => _FrameCropEditorState();
}

class _FrameCropEditorState extends State<FrameCropEditor> {
  final _transform = TransformationController();
  ImageStream? _stream;
  late final _listener = ImageStreamListener(_onImage, onError: _onError);
  Size? _imageSize;
  bool _hasFailed = false;

  /// Window size and crop the transform was last set for.
  Size? _window;
  FrameCrop? _shownCrop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(FrameCropEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      _imageSize = null;
      _window = null;
      _resolve();
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _transform.dispose();
    super.dispose();
  }

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool _) {
    final size = Size(
      info.image.width.toDouble(),
      info.image.height.toDouble(),
    );
    info.dispose();
    if (!mounted || size == _imageSize) return;
    setState(() => _imageSize = size);
  }

  void _onError(Object _, StackTrace? _) {
    if (mounted) setState(() => _hasFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final imageSize = _imageSize;
    final crop = widget.crop;
    if (imageSize != null && crop == null) {
      // E.g. back from "whole" without a section set before.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.crop == null) {
          widget.onChanged(
            FrameCrop.initial(imageSize.width, imageSize.height),
          );
        }
      });
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF48484A)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: AspectRatio(
          aspectRatio: frameAspect,
          child: ClipRect(
            child: ColoredBox(
              color: Colors.black,
              child: _hasFailed
                  ? const Center(
                      child: Icon(
                        Icons.broken_image,
                        color: Colors.white54,
                        size: 48,
                      ),
                    )
                  : imageSize == null || crop == null
                  ? const Center(child: CircularProgressIndicator())
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final window = constraints.biggest;
                        return crop.isWhole
                            ? _whole(window, imageSize)
                            : _movable(window, imageSize, crop);
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _blurred() => ImageFiltered(
    imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
    child: Image(image: widget.image, fit: BoxFit.cover),
  );

  Widget _whole(Size window, Size imageSize) {
    final shown = applyBoxFit(BoxFit.contain, imageSize, window).destination;
    final photo = Alignment.center.inscribe(shown, Offset.zero & window);
    return Stack(
      fit: StackFit.expand,
      children: [
        _blurred(),
        const ColoredBox(color: Color(0x33000000)),
        Image(image: widget.image, fit: BoxFit.contain),
        Positioned.fromRect(
          rect: photo,
          child: CustomPaint(painter: FacesPainter(widget.faces)),
        ),
      ],
    );
  }

  Widget _movable(Size window, Size imageSize, FrameCrop crop) {
    final cover = coverSize(imageSize, window);
    if (window != _window || crop != _shownCrop) {
      _window = window;
      _shownCrop = crop;
      _transform.value = transformFor(crop, cover, window);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        // Seen where the photo is zoomed out smaller than the window - as
        // the frame shows it.
        _blurred(),
        const ColoredBox(color: Color(0x33000000)),
        InteractiveViewer(
          transformationController: _transform,
          constrained: false,
          minScale: minScaleFor(cover, window),
          maxScale: maxScale,
          // Free here, kept in place by [clampTransform] on every move.
          boundaryMargin: const EdgeInsets.all(double.infinity),
          onInteractionUpdate: (_) => _transform.value = clampTransform(
            _transform.value,
            cover,
            window,
          ),
          onInteractionEnd: (_) {
            final changed = cropFor(_transform.value, cover, window);
            _shownCrop = changed;
            widget.onChanged(changed);
          },
          child: SizedBox.fromSize(
            size: cover,
            child: CustomPaint(
              foregroundPainter: FacesPainter(
                widget.faces,
                transform: _transform,
              ),
              child: Image(image: widget.image, fit: BoxFit.fill),
            ),
          ),
        ),
      ],
    );
  }
}

/// Frames [faces] (in units of the painted size). With [transform], the
/// lines keep their width however far the photo is zoomed.
class FacesPainter extends CustomPainter {
  FacesPainter(this.faces, {this.transform}) : super(repaint: transform);

  final List<Rect> faces;
  final TransformationController? transform;

  @override
  void paint(Canvas canvas, Size size) {
    if (faces.isEmpty) return;
    final scale = transform?.value.storage[0] ?? 1;
    final shadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 / scale
      ..color = const Color(0x66000000);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 / scale
      ..color = Colors.white;
    for (final face in faces) {
      final rect = Rect.fromLTRB(
        face.left * size.width,
        face.top * size.height,
        face.right * size.width,
        face.bottom * size.height,
      );
      final rounded = RRect.fromRectAndRadius(
        rect,
        Radius.circular(rect.shortestSide * 0.12),
      );
      canvas
        ..drawRRect(rounded, shadow)
        ..drawRRect(rounded, line);
    }
  }

  @override
  bool shouldRepaint(FacesPainter oldDelegate) =>
      oldDelegate.faces != faces || oldDelegate.transform != transform;
}

const maxScale = 8.0;

/// The photo scaled so it just covers the [window].
Size coverSize(Size image, Size window) {
  final scale = [
    window.width / image.width,
    window.height / image.height,
  ].reduce((a, b) => a > b ? a : b);
  return Size(image.width * scale, image.height * scale);
}

/// Zoomed out at most until the whole photo is in the [window].
double minScaleFor(Size cover, Size window) => [
  window.width / cover.width,
  window.height / cover.height,
].reduce((a, b) => a < b ? a : b);

/// [transform] moved so the photo covers the [window] where it is larger
/// than it, and sits in the middle where it is smaller.
Matrix4 clampTransform(Matrix4 transform, Size cover, Size window) {
  final scale = transform.storage[0];
  double clamp(double offset, double photo, double window) => photo >= window
      ? offset.clamp(window - photo, 0.0)
      : (window - photo) / 2;
  final dx = clamp(transform.storage[12], cover.width * scale, window.width);
  final dy = clamp(transform.storage[13], cover.height * scale, window.height);
  if (dx == transform.storage[12] && dy == transform.storage[13]) {
    return transform;
  }
  return transform.clone()
    ..storage[12] = dx
    ..storage[13] = dy;
}

/// The transform that shows [crop] of a photo laid out at [cover] size in
/// the [window].
Matrix4 transformFor(FrameCrop crop, Size cover, Size window) {
  final rect = crop.rect;
  final scale = (window.width / (rect.width * cover.width)).clamp(
    minScaleFor(cover, window),
    maxScale,
  );
  return clampTransform(
    Matrix4.translationValues(
      -rect.left * cover.width * scale,
      -rect.top * cover.height * scale,
      0,
      // z too, as InteractiveViewer scales it - it reads the largest.
    )..multiply(Matrix4.diagonal3Values(scale, scale, scale)),
    cover,
    window,
  );
}

/// The part of the photo the [window] shows under [transform] - past 0 or
/// 1 where the window shows more than the photo.
FrameCrop cropFor(Matrix4 transform, Size cover, Size window) {
  final scale = transform.storage[0];
  final dx = transform.storage[12];
  final dy = transform.storage[13];
  double x(double windowX) => (windowX - dx) / scale / cover.width;
  double y(double windowY) => (windowY - dy) / scale / cover.height;
  return FrameCrop(
    Rect.fromLTRB(x(0), y(0), x(window.width), y(window.height)),
  );
}
