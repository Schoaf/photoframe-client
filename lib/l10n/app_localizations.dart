import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @stepUpload.
  ///
  /// In de, this message translates to:
  /// **'Hochladen'**
  String get stepUpload;

  /// No description provided for @stepAddToAlbum.
  ///
  /// In de, this message translates to:
  /// **'Ins Album legen'**
  String get stepAddToAlbum;

  /// No description provided for @stepSaveCrop.
  ///
  /// In de, this message translates to:
  /// **'Ausschnitt speichern'**
  String get stepSaveCrop;

  /// No description provided for @uploadErrorTitle.
  ///
  /// In de, this message translates to:
  /// **'Fehler bei: {step}'**
  String uploadErrorTitle(String step);

  /// No description provided for @errorNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Die Synology erlaubt das diesem Benutzer nicht (Fehler 105).'**
  String get errorNotAllowed;

  /// No description provided for @errorInvalidParameter.
  ///
  /// In de, this message translates to:
  /// **'Die Synology hat die Anfrage nicht verstanden (Fehler 120).'**
  String get errorInvalidParameter;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Verbindungsfehler: {details}'**
  String errorNetwork(String details);

  /// No description provided for @profile.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @queueTitle.
  ///
  /// In de, this message translates to:
  /// **'Warteschlange'**
  String get queueTitle;

  /// No description provided for @queueEmpty.
  ///
  /// In de, this message translates to:
  /// **'Alle Fotos sind hochgeladen.'**
  String get queueEmpty;

  /// No description provided for @queueWaiting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto wartet} other{{count} Fotos warten}}'**
  String queueWaiting(int count);

  /// No description provided for @removeFromQueue.
  ///
  /// In de, this message translates to:
  /// **'Nicht hochladen'**
  String get removeFromQueue;

  /// No description provided for @failedStayInQueue.
  ///
  /// In de, this message translates to:
  /// **'Was nicht ging, bleibt in der Warteschlange im Profil – zum späteren Nochmal-Versuchen.'**
  String get failedStayInQueue;

  /// No description provided for @frameAlbum.
  ///
  /// In de, this message translates to:
  /// **'Album für den Rahmen'**
  String get frameAlbum;

  /// No description provided for @biometricLock.
  ///
  /// In de, this message translates to:
  /// **'Mit Face ID / Fingerabdruck sperren'**
  String get biometricLock;

  /// No description provided for @biometricLockHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Öffnen der App muss man sich ausweisen.'**
  String get biometricLockHint;

  /// No description provided for @unlockReason.
  ///
  /// In de, this message translates to:
  /// **'Entsperre PhotoFrame Client'**
  String get unlockReason;

  /// No description provided for @appLocked.
  ///
  /// In de, this message translates to:
  /// **'App gesperrt'**
  String get appLocked;

  /// No description provided for @unlock.
  ///
  /// In de, this message translates to:
  /// **'Entsperren'**
  String get unlock;

  /// No description provided for @diagnosticLogTitle.
  ///
  /// In de, this message translates to:
  /// **'Diagnose-Protokoll'**
  String get diagnosticLogTitle;

  /// No description provided for @diagnosticLogSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Zeichnet Fehler und Verbindungen auf, damit sich ein Problem finden lässt – ohne Fotos, Passwörter oder Sitzungsdaten. Beim Ausschalten wird es gelöscht.'**
  String get diagnosticLogSubtitle;

  /// No description provided for @diagnosticLogSendButton.
  ///
  /// In de, this message translates to:
  /// **'Diagnose senden'**
  String get diagnosticLogSendButton;

  /// No description provided for @diagnosticLogEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts aufgezeichnet.'**
  String get diagnosticLogEmpty;

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'PhotoFrame Client'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In de, this message translates to:
  /// **'Bei Synology Photos anmelden'**
  String get loginTitle;

  /// No description provided for @loginHint.
  ///
  /// In de, this message translates to:
  /// **'Mit deinem Synology-Konto. Das Album für den Fotorahmen muss mit dir geteilt sein, mit dem Recht hochzuladen.'**
  String get loginHint;

  /// No description provided for @serverUrl.
  ///
  /// In de, this message translates to:
  /// **'Adresse der Synology'**
  String get serverUrl;

  /// No description provided for @serverUrlHint.
  ///
  /// In de, this message translates to:
  /// **'https://nas.example.com:5001'**
  String get serverUrlHint;

  /// No description provided for @user.
  ///
  /// In de, this message translates to:
  /// **'Benutzer'**
  String get user;

  /// No description provided for @password.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get password;

  /// No description provided for @login.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get login;

  /// No description provided for @loginWrongPassword.
  ///
  /// In de, this message translates to:
  /// **'Benutzer oder Passwort stimmt nicht.'**
  String get loginWrongPassword;

  /// No description provided for @loginTwoFactor.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Konto ist die 2-Faktor-Anmeldung aktiv. Die App kann das noch nicht – bitte ein Konto ohne 2-Faktor verwenden.'**
  String get loginTwoFactor;

  /// No description provided for @loginNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Dieses Konto darf sich nicht anmelden (Berechtigung in DSM fehlt).'**
  String get loginNotAllowed;

  /// No description provided for @loginUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Die Synology ist unter dieser Adresse nicht erreichbar.'**
  String get loginUnreachable;

  /// No description provided for @errorCode.
  ///
  /// In de, this message translates to:
  /// **'Fehler {code} der Synology.'**
  String errorCode(int code);

  /// No description provided for @chooseAlbum.
  ///
  /// In de, this message translates to:
  /// **'Album für den Fotorahmen'**
  String get chooseAlbum;

  /// No description provided for @noAlbums.
  ///
  /// In de, this message translates to:
  /// **'Keine Alben gefunden. Lege in Synology Photos ein Album an oder lass dir eines freigeben.'**
  String get noAlbums;

  /// No description provided for @sharedAlbum.
  ///
  /// In de, this message translates to:
  /// **'Geteilt mit dir'**
  String get sharedAlbum;

  /// No description provided for @photoCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto} other{{count} Fotos}}'**
  String photoCount(int count);

  /// No description provided for @addPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos hinzufügen'**
  String get addPhotos;

  /// No description provided for @refresh.
  ///
  /// In de, this message translates to:
  /// **'Neu laden'**
  String get refresh;

  /// No description provided for @logout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logout;

  /// No description provided for @emptyAlbum.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Fotos im Album.'**
  String get emptyAlbum;

  /// No description provided for @loadFailed.
  ///
  /// In de, this message translates to:
  /// **'Laden fehlgeschlagen: {message}'**
  String loadFailed(String message);

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Nochmal'**
  String get retry;

  /// No description provided for @photoOf.
  ///
  /// In de, this message translates to:
  /// **'Foto {index} von {count}'**
  String photoOf(int index, int count);

  /// No description provided for @showPart.
  ///
  /// In de, this message translates to:
  /// **'Ausschnitt'**
  String get showPart;

  /// No description provided for @showWhole.
  ///
  /// In de, this message translates to:
  /// **'Ganzes Foto'**
  String get showWhole;

  /// No description provided for @cropHint.
  ///
  /// In de, this message translates to:
  /// **'Mit zwei Fingern zoomen und das Foto verschieben, bis es im Rahmen schön aussieht.'**
  String get cropHint;

  /// No description provided for @previousPhoto.
  ///
  /// In de, this message translates to:
  /// **'Voriges Foto'**
  String get previousPhoto;

  /// No description provided for @nextPhoto.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Foto'**
  String get nextPhoto;

  /// No description provided for @wholeHint.
  ///
  /// In de, this message translates to:
  /// **'Der Rahmen zeigt das ganze Foto, daneben eine unscharfe Kopie.'**
  String get wholeHint;

  /// No description provided for @uploadAll.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Hochladen} other{Alle {count} hochladen}}'**
  String uploadAll(int count);

  /// No description provided for @uploading.
  ///
  /// In de, this message translates to:
  /// **'Lade hoch …'**
  String get uploading;

  /// No description provided for @uploadDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto im Album} other{{count} Fotos im Album}}'**
  String uploadDone(int count);

  /// No description provided for @uploadFailed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto ging nicht} other{{count} Fotos gingen nicht}}'**
  String uploadFailed(int count);

  /// No description provided for @done.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get done;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get saved;

  /// No description provided for @removeFromAlbum.
  ///
  /// In de, this message translates to:
  /// **'Aus dem Album nehmen'**
  String get removeFromAlbum;

  /// No description provided for @removeFromAlbumConfirm.
  ///
  /// In de, this message translates to:
  /// **'Das Foto verschwindet vom Fotorahmen. Auf der Synology bleibt es erhalten.'**
  String get removeFromAlbumConfirm;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @remove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get remove;

  /// No description provided for @discardTitle.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen?'**
  String get discardTitle;

  /// No description provided for @discardText.
  ///
  /// In de, this message translates to:
  /// **'Die ausgewählten Fotos werden nicht hochgeladen.'**
  String get discardText;

  /// No description provided for @discard.
  ///
  /// In de, this message translates to:
  /// **'Nicht hochladen'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get keepEditing;

  /// No description provided for @noCrop.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Ausschnitt gesetzt'**
  String get noCrop;

  /// No description provided for @certificateTitle.
  ///
  /// In de, this message translates to:
  /// **'Zertifikat vertrauen?'**
  String get certificateTitle;

  /// No description provided for @certificateText.
  ///
  /// In de, this message translates to:
  /// **'{host} verwendet ein Zertifikat, das nicht von einer bekannten Stelle signiert ist – bei einer Synology mit selbst signiertem Zertifikat ist das normal. Vertraue ihm nur, wenn du sicher bist, dass es deine ist. Den Fingerabdruck zeigt DSM unter Systemsteuerung › Sicherheit › Zertifikat.'**
  String certificateText(String host);

  /// No description provided for @certificateIssuedTo.
  ///
  /// In de, this message translates to:
  /// **'Ausgestellt für: {subject}'**
  String certificateIssuedTo(String subject);

  /// No description provided for @certificateTrust.
  ///
  /// In de, this message translates to:
  /// **'Vertrauen'**
  String get certificateTrust;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
