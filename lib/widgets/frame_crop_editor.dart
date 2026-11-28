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
  });

  final ImageProvider image;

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
                            ? _whole()
                            : _movable(window, imageSize, crop);
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _whole() => Stack(
    fit: StackFit.expand,
    children: [
      ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Image(image: widget.image, fit: BoxFit.cover),
      ),
      const ColoredBox(color: Color(0x33000000)),
      Image(image: widget.image, fit: BoxFit.contain),
    ],
  );

  Widget _movable(Size window, Size imageSize, FrameCrop crop) {
    final cover = coverSize(imageSize, window);
    if (window != _window || crop != _shownCrop) {
      _window = window;
      _shownCrop = crop;
      _transform.value = transformFor(crop, cover, window);
    }
    return InteractiveViewer(
      transformationController: _transform,
      constrained: false,
      minScale: 1,
      maxScale: 8,
      onInteractionEnd: (_) {
        final changed = cropFor(_transform.value, cover, window);
        _shownCrop = changed;
        widget.onChanged(changed);
      },
      child: SizedBox.fromSize(
        size: cover,
        child: Image(image: widget.image, fit: BoxFit.fill),
      ),
    );
  }
}

/// The photo scaled so it just covers the [window].
Size coverSize(Size image, Size window) {
  final scale = [
    window.width / image.width,
    window.height / image.height,
  ].reduce((a, b) => a > b ? a : b);
  return Size(image.width * scale, image.height * scale);
}

/// The transform that shows [crop] of a photo laid out at [cover] size in
/// the [window].
Matrix4 transformFor(FrameCrop crop, Size cover, Size window) {
  final rect = crop.rect;
  final scale = (window.width / (rect.width * cover.width)).clamp(1.0, 8.0);
  return Matrix4.translationValues(
    -rect.left * cover.width * scale,
    -rect.top * cover.height * scale,
    0,
  )..multiply(Matrix4.diagonal3Values(scale, scale, 1));
}

/// The part of the photo the [window] shows under [transform].
FrameCrop cropFor(Matrix4 transform, Size cover, Size window) {
  final scale = transform.getMaxScaleOnAxis();
  final dx = transform.storage[12];
  final dy = transform.storage[13];
  double x(double windowX) =>
      ((windowX - dx) / scale / cover.width).clamp(0.0, 1.0);
  double y(double windowY) =>
      ((windowY - dy) / scale / cover.height).clamp(0.0, 1.0);
  return FrameCrop(
    Rect.fromLTRB(x(0), y(0), x(window.width), y(window.height)),
  );
}
