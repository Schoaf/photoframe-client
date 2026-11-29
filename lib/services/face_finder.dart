import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../models/frame_crop.dart';
import 'diagnostic_log.dart';
import 'image_size.dart';

/// The faces on a photo, each in units of its width and height, and the
/// default part around them.
typedef FoundFaces = ({List<Rect> faces, FrameCrop crop});

/// Finds faces on the phone (ML Kit, nothing leaves it) to place the
/// default part around them.
class FaceFinder {
  final _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.05,
    ),
  );

  /// Plenty for faces of 5 % - the full photo (48 megapixels and more) made
  /// ML Kit run the app out of memory.
  static const _edge = 1024;

  /// The faces of the photo at [path] and the default part around them;
  /// null when the photo can't be read.
  Future<FoundFaces?> find(String path) async {
    File? copy;
    try {
      // Upright already, as Flutter applies the EXIF rotation - and PNG
      // carries none, so ML Kit sees it the same way.
      final image = await _decode(
        previewOf(FileImage(File(path)), edge: _edge),
      );
      final width = image.width.toDouble();
      final height = image.height.toDouble();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      copy = File(
        '${Directory.systemTemp.path}/faces_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await copy.writeAsBytes(png!.buffer.asUint8List(), flush: true);
      final faces = await _detector.processImage(
        InputImage.fromFilePath(copy.path),
      );
      DiagnosticLog.instance.info('Faces found: ${faces.length}');
      final rects = [
        for (final face in faces)
          Rect.fromLTRB(
            face.boundingBox.left / width,
            face.boundingBox.top / height,
            face.boundingBox.right / width,
            face.boundingBox.bottom / height,
          ),
      ];
      return (faces: rects, crop: FrameCrop.aroundFaces(width, height, rects));
    } catch (error, stackTrace) {
      DiagnosticLog.instance.error('face finder', error, stackTrace);
      return null;
    } finally {
      try {
        await copy?.delete();
      } on FileSystemException {
        // Temporary anyway.
      }
    }
  }

  Future<ui.Image> _decode(ImageProvider image) {
    final completer = Completer<ui.Image>();
    final stream = image.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!completer.isCompleted) completer.complete(info.image.clone());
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

  Future<void> close() => _detector.close();
}
