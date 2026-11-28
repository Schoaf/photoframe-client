import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/app_localizations.dart';
import 'screens/album_screen.dart';
import 'screens/login_screen.dart';
import 'services/certificate_trust.dart';
import 'state/account.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final trust = await CertificateTrust.load();
  HttpOverrides.global = trust;
  runApp(
    ProviderScope(
      overrides: [certificateTrustProvider.overrideWithValue(trust)],
      child: const PhotoFrameClientApp(),
    ),
  );
}

class PhotoFrameClientApp extends ConsumerWidget {
  const PhotoFrameClientApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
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
        AsyncData() => const AlbumScreen(),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}
