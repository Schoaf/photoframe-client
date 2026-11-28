import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../models/frame_crop.dart';
import 'diagnostic_log.dart';
import 'image_size.dart';

/// Finds faces on the phone (ML Kit, nothing leaves it) to place the
/// default part around them.
class FaceFinder {
  final _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.05,
    ),
  );

  /// The default part of the photo at [path], around its faces if any;
  /// null when the photo can't be read.
  Future<FrameCrop?> cropFor(String path) async {
    try {
      final upright = await _uprightSize(path);
      final faces = await _detector.processImage(InputImage.fromFilePath(path));
      DiagnosticLog.instance.info('Faces found: ${faces.length}');
      return FrameCrop.aroundFaces(upright.width, upright.height, [
        for (final face in faces)
          Rect.fromLTRB(
            face.boundingBox.left / upright.width,
            face.boundingBox.top / upright.height,
            face.boundingBox.right / upright.width,
            face.boundingBox.bottom / upright.height,
          ),
      ]);
    } catch (error, stackTrace) {
      DiagnosticLog.instance.error('face finder', error, stackTrace);
      return null;
    }
  }

  /// Full size as shown, i.e. after the EXIF rotation that ML Kit applies
  /// too: the stored size, turned when a small decoded copy is turned.
  Future<Size> _uprightSize(String path) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final stored = Size(
      descriptor.width.toDouble(),
      descriptor.height.toDouble(),
    );
    descriptor.dispose();
    buffer.dispose();
    final shown = await imageSize(previewOf(FileImage(File(path)), edge: 64));
    final isTurned =
        (stored.width > stored.height) != (shown.width > shown.height);
    return isTurned ? stored.flipped : stored;
  }

  Future<void> close() => _detector.close();
}
