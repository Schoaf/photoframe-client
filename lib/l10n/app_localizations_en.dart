// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get stepUpload => 'Upload';

  @override
  String get stepAddToAlbum => 'Add to the album';

  @override
  String get stepSaveCrop => 'Save the section';

  @override
  String uploadErrorTitle(String step) {
    return 'Failed at: $step';
  }

  @override
  String get errorNotAllowed =>
      'The Synology doesn\'t allow this user to do that (error 105).';

  @override
  String get errorInvalidParameter =>
      'The Synology didn\'t understand the request (error 120).';

  @override
  String errorNetwork(String details) {
    return 'Connection error: $details';
  }

  @override
  String get profile => 'Profile';

  @override
  String get queueTitle => 'Upload queue';

  @override
  String get queueEmpty => 'All photos are uploaded.';

  @override
  String queueWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos waiting',
      one: '1 photo waiting',
    );
    return '$_temp0';
  }

  @override
  String get removeFromQueue => 'Don\'t upload';

  @override
  String get failedStayInQueue =>
      'What failed stays in the upload queue in your profile, to try again later.';

  @override
  String get frameAlbum => 'Album for the frame';

  @override
  String get biometricLock => 'Lock with Face ID / fingerprint';

  @override
  String get biometricLockHint => 'Opening the app asks who you are.';

  @override
  String get unlockReason => 'Unlock PhotoFrame Client';

  @override
  String get appLocked => 'App locked';

  @override
  String get unlock => 'Unlock';

  @override
  String get diagnosticLogTitle => 'Diagnostic log';

  @override
  String get diagnosticLogSubtitle =>
      'Records errors and connections so a problem can be found – without photos, passwords or session data. Turning it off deletes it.';

  @override
  String get diagnosticLogSendButton => 'Send diagnostics';

  @override
  String get diagnosticLogEmpty => 'Nothing recorded yet.';

  @override
  String get appTitle => 'PhotoFrame Client';

  @override
  String get loginTitle => 'Sign in to Synology Photos';

  @override
  String get loginHint =>
      'With your Synology account. The photo frame\'s album must be shared with you, with permission to upload.';

  @override
  String get serverUrl => 'Synology address';

  @override
  String get serverUrlHint => 'https://nas.example.com:5001';

  @override
  String get user => 'User';

  @override
  String get password => 'Password';

  @override
  String get login => 'Sign in';

  @override
  String get loginWrongPassword => 'Wrong user or password.';

  @override
  String get loginTwoFactor =>
      'This account uses 2-factor sign-in, which the app can\'t do yet – please use an account without it.';

  @override
  String get loginNotAllowed =>
      'This account may not sign in (missing DSM permission).';

  @override
  String get loginUnreachable =>
      'The Synology can\'t be reached at this address.';

  @override
  String errorCode(int code) {
    return 'Synology error $code.';
  }

  @override
  String get chooseAlbum => 'Album for the photo frame';

  @override
  String get noAlbums =>
      'No albums found. Create one in Synology Photos or have one shared with you.';

  @override
  String get sharedAlbum => 'Shared with you';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get addPhotos => 'Add photos';

  @override
  String get refresh => 'Reload';

  @override
  String get logout => 'Sign out';

  @override
  String get emptyAlbum => 'No photos in the album yet.';

  @override
  String loadFailed(String message) {
    return 'Loading failed: $message';
  }

  @override
  String get retry => 'Retry';

  @override
  String photoOf(int index, int count) {
    return 'Photo $index of $count';
  }

  @override
  String get showPart => 'Section';

  @override
  String get showWhole => 'Whole photo';

  @override
  String get cropHint =>
      'Pinch to zoom and drag the photo until it looks right in the frame.';

  @override
  String get previousPhoto => 'Previous photo';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get wholeHint =>
      'The frame shows the whole photo with a blurred copy beside it.';

  @override
  String uploadAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Upload all $count',
      one: 'Upload',
    );
    return '$_temp0';
  }

  @override
  String get uploading => 'Uploading …';

  @override
  String uploadDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos in the album',
      one: '1 photo in the album',
    );
    return '$_temp0';
  }

  @override
  String uploadFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos failed',
      one: '1 photo failed',
    );
    return '$_temp0';
  }

  @override
  String get done => 'Done';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get removeFromAlbum => 'Take out of the album';

  @override
  String get removeFromAlbumConfirm =>
      'The photo disappears from the photo frame. It stays on the Synology.';

  @override
  String get cancel => 'Cancel';

  @override
  String get remove => 'Remove';

  @override
  String get discardTitle => 'Cancel?';

  @override
  String get discardText => 'The selected photos won\'t be uploaded.';

  @override
  String get discard => 'Don\'t upload';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get noCrop => 'No section set yet';

  @override
  String get certificateTitle => 'Trust this certificate?';

  @override
  String certificateText(String host) {
    return '$host uses a certificate that isn\'t signed by a known authority – normal for a Synology with a self-signed certificate. Only trust it if you\'re sure it\'s yours. DSM shows the fingerprint under Control Panel › Security › Certificate.';
  }

  @override
  String certificateIssuedTo(String subject) {
    return 'Issued to: $subject';
  }

  @override
  String get certificateTrust => 'Trust';
}
