import 'dart:async';

import 'package:flutter/widgets.dart';

/// The size of [image] as shown, i.e. upright after its EXIF rotation.
Future<Size> imageSize(ImageProvider image) {
  final completer = Completer<Size>();
  final stream = image.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) {
        completer.complete(
          Size(info.image.width.toDouble(), info.image.height.toDouble()),
        );
      }
      info.dispose();
      stream.removeListener(listener);
    },
    onError: (error, stackTrace) {
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

/// A phone photo decoded at most [edge] pixels wide or high - the editor
/// doesn't need 48 megapixels in memory.
ImageProvider previewOf(ImageProvider image, {int edge = 2048}) => ResizeImage(
  image,
  width: edge,
  height: edge,
  policy: ResizeImagePolicy.fit,
  allowUpscaling: false,
);
