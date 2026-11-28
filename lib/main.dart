import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/app_localizations.dart';
import 'screens/album_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/login_screen.dart';
import 'services/biometric_lock.dart';
import 'services/certificate_trust.dart';
import 'services/diagnostic_log.dart';
import 'state/account.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DiagnosticLog.instance.load();
  _logUnhandledErrors();
  DiagnosticLog.instance.info('App started');
  final trust = await CertificateTrust.load();
  HttpOverrides.global = trust;
  final isLocked = await BiometricLock().isEnabled();
  runApp(
    ProviderScope(
      overrides: [
        certificateTrustProvider.overrideWithValue(trust),
        isLockedProvider.overrideWith(
          () => IsLockedNotifier(initial: isLocked),
        ),
      ],
      child: const PhotoFrameClientApp(),
    ),
  );
}

/// Crashes, uncaught errors and debugPrint go to the diagnostic log too -
/// which drops them unless the user turned it on.
void _logUnhandledErrors() {
  final presentError = FlutterError.onError;
  FlutterError.onError = (details) {
    DiagnosticLog.instance.error('Flutter', details.exception, details.stack);
    presentError?.call(details);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stackTrace) {
    DiagnosticLog.instance.error('Uncaught', error, stackTrace);
    return false;
  };
  final print = debugPrint;
  debugPrint = (message, {wrapWidth}) {
    if (message != null) DiagnosticLog.instance.info(message);
    print(message, wrapWidth: wrapWidth);
  };
}

class PhotoFrameClientApp extends ConsumerWidget {
  const PhotoFrameClientApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    final isLocked = ref.watch(isLockedProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: switch (account) {
        AsyncData(value: null) || AsyncError() => const LoginScreen(),
        AsyncData() when isLocked => const LockScreen(),
        AsyncData() => const AlbumScreen(),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}
