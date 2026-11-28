import 'package:dio/dio.dart';

import '../l10n/app_localizations.dart';
import '../state/upload_queue.dart';
import 'synology_photos_client.dart';

/// [error] in words for the user, with what's needed to find the cause.
String errorText(AppLocalizations l10n, Object error) => switch (error) {
  SynologyException(isNotAllowed: true) => l10n.errorNotAllowed,
  SynologyException(code: 120) => l10n.errorInvalidParameter,
  SynologyException(:final code) => l10n.errorCode(code),
  DioException(:final type, :final response) => l10n.errorNetwork(
    [
      type.name,
      if (response?.statusCode case final status?) 'HTTP $status',
      if (error.error case final cause?) '$cause',
    ].join(' · '),
  ),
  _ => '$error',
};

/// The upload steps' names and the errors in words, for the upload queue.
UploadTexts uploadTexts(AppLocalizations l10n) => (
  upload: l10n.stepUpload,
  addToAlbum: l10n.stepAddToAlbum,
  saveCrop: l10n.stepSaveCrop,
  describe: (error) => errorText(l10n, error),
);
