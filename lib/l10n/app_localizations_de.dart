// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get stepUpload => 'Hochladen';

  @override
  String get stepAddToAlbum => 'Ins Album legen';

  @override
  String get stepSaveCrop => 'Ausschnitt speichern';

  @override
  String uploadErrorTitle(String step) {
    return 'Fehler bei: $step';
  }

  @override
  String get errorNotAllowed =>
      'Die Synology erlaubt das diesem Benutzer nicht (Fehler 105).';

  @override
  String get errorInvalidParameter =>
      'Die Synology hat die Anfrage nicht verstanden (Fehler 120).';

  @override
  String errorNetwork(String details) {
    return 'Verbindungsfehler: $details';
  }

  @override
  String get profile => 'Profil';

  @override
  String get queueTitle => 'Warteschlange';

  @override
  String get queueEmpty => 'Alle Fotos sind hochgeladen.';

  @override
  String queueWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos warten',
      one: '1 Foto wartet',
    );
    return '$_temp0';
  }

  @override
  String get removeFromQueue => 'Nicht hochladen';

  @override
  String get failedStayInQueue =>
      'Was nicht ging, bleibt in der Warteschlange im Profil – zum späteren Nochmal-Versuchen.';

  @override
  String get frameAlbum => 'Album für den Rahmen';

  @override
  String get biometricLock => 'Mit Face ID / Fingerabdruck sperren';

  @override
  String get biometricLockHint =>
      'Beim Öffnen der App muss man sich ausweisen.';

  @override
  String get unlockReason => 'Entsperre PhotoFrame Client';

  @override
  String get appLocked => 'App gesperrt';

  @override
  String get unlock => 'Entsperren';

  @override
  String get diagnosticLogTitle => 'Diagnose-Protokoll';

  @override
  String get diagnosticLogSubtitle =>
      'Zeichnet Fehler und Verbindungen auf, damit sich ein Problem finden lässt – ohne Fotos, Passwörter oder Sitzungsdaten. Beim Ausschalten wird es gelöscht.';

  @override
  String get diagnosticLogSendButton => 'Diagnose senden';

  @override
  String get diagnosticLogEmpty => 'Noch nichts aufgezeichnet.';

  @override
  String get appTitle => 'PhotoFrame Client';

  @override
  String get loginTitle => 'Bei Synology Photos anmelden';

  @override
  String get loginHint =>
      'Mit deinem Synology-Konto. Das Album für den Fotorahmen muss mit dir geteilt sein, mit dem Recht hochzuladen.';

  @override
  String get serverUrl => 'Adresse der Synology';

  @override
  String get serverUrlHint => 'https://nas.example.com:5001';

  @override
  String get user => 'Benutzer';

  @override
  String get password => 'Passwort';

  @override
  String get login => 'Anmelden';

  @override
  String get loginWrongPassword => 'Benutzer oder Passwort stimmt nicht.';

  @override
  String get loginTwoFactor =>
      'Für dieses Konto ist die 2-Faktor-Anmeldung aktiv. Die App kann das noch nicht – bitte ein Konto ohne 2-Faktor verwenden.';

  @override
  String get loginNotAllowed =>
      'Dieses Konto darf sich nicht anmelden (Berechtigung in DSM fehlt).';

  @override
  String get loginUnreachable =>
      'Die Synology ist unter dieser Adresse nicht erreichbar.';

  @override
  String errorCode(int code) {
    return 'Fehler $code der Synology.';
  }

  @override
  String get chooseAlbum => 'Album für den Fotorahmen';

  @override
  String get noAlbums =>
      'Keine Alben gefunden. Lege in Synology Photos ein Album an oder lass dir eines freigeben.';

  @override
  String get sharedAlbum => 'Geteilt mit dir';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
    );
    return '$_temp0';
  }

  @override
  String get addPhotos => 'Fotos hinzufügen';

  @override
  String get refresh => 'Neu laden';

  @override
  String get logout => 'Abmelden';

  @override
  String get emptyAlbum => 'Noch keine Fotos im Album.';

  @override
  String loadFailed(String message) {
    return 'Laden fehlgeschlagen: $message';
  }

  @override
  String get retry => 'Nochmal';

  @override
  String photoOf(int index, int count) {
    return 'Foto $index von $count';
  }

  @override
  String get showPart => 'Ausschnitt';

  @override
  String get showWhole => 'Ganzes Foto';

  @override
  String get cropHint =>
      'Mit zwei Fingern zoomen und das Foto verschieben, bis es im Rahmen schön aussieht.';

  @override
  String get previousPhoto => 'Voriges Foto';

  @override
  String get nextPhoto => 'Nächstes Foto';

  @override
  String get wholeHint =>
      'Der Rahmen zeigt das ganze Foto, daneben eine unscharfe Kopie.';

  @override
  String uploadAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count hochladen',
      one: 'Hochladen',
    );
    return '$_temp0';
  }

  @override
  String get uploading => 'Lade hoch …';

  @override
  String uploadDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos im Album',
      one: '1 Foto im Album',
    );
    return '$_temp0';
  }

  @override
  String uploadFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos gingen nicht',
      one: '1 Foto ging nicht',
    );
    return '$_temp0';
  }

  @override
  String get done => 'Fertig';

  @override
  String get save => 'Speichern';

  @override
  String get saved => 'Gespeichert';

  @override
  String get removeFromAlbum => 'Aus dem Album nehmen';

  @override
  String get removeFromAlbumConfirm =>
      'Das Foto verschwindet vom Fotorahmen. Auf der Synology bleibt es erhalten.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get remove => 'Entfernen';

  @override
  String get discardTitle => 'Abbrechen?';

  @override
  String get discardText => 'Die ausgewählten Fotos werden nicht hochgeladen.';

  @override
  String get discard => 'Nicht hochladen';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String get noCrop => 'Noch kein Ausschnitt gesetzt';

  @override
  String get certificateTitle => 'Zertifikat vertrauen?';

  @override
  String certificateText(String host) {
    return '$host verwendet ein Zertifikat, das nicht von einer bekannten Stelle signiert ist – bei einer Synology mit selbst signiertem Zertifikat ist das normal. Vertraue ihm nur, wenn du sicher bist, dass es deine ist. Den Fingerabdruck zeigt DSM unter Systemsteuerung › Sicherheit › Zertifikat.';
  }

  @override
  String certificateIssuedTo(String subject) {
    return 'Ausgestellt für: $subject';
  }

  @override
  String get certificateTrust => 'Vertrauen';
}
