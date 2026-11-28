import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lets the user trust their NAS's self-signed certificate: the first time
/// it's rejected the login asks, afterwards exactly that certificate is
/// accepted for that host. A different one is rejected again.
///
/// Installed as [HttpOverrides.global], so it covers the API calls and the
/// thumbnails alike.
class CertificateTrust extends HttpOverrides {
  CertificateTrust._(this._trusted);

  static const _prefsKey = 'trusted_certificates';

  /// Host -> SHA-256 of the certificate.
  final Map<String, String> _trusted;
  final _rejected = <String, X509Certificate>{};

  static Future<CertificateTrust> load() async {
    final prefs = await SharedPreferences.getInstance();
    return CertificateTrust._({
      for (final entry in prefs.getStringList(_prefsKey) ?? const <String>[])
        if (entry.split(' ') case [final host, final fingerprint])
          host: fingerprint,
    });
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..badCertificateCallback = (certificate, host, port) {
          if (_trusted[host] == fingerprintOf(certificate)) return true;
          _rejected[host] = certificate;
          return false;
        };

  /// The untrusted certificate [host] presented last, if any.
  X509Certificate? rejectedFor(String host) => _rejected[host];

  Future<void> trust(String host, X509Certificate certificate) async {
    _trusted[host] = fingerprintOf(certificate);
    _rejected.remove(host);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, [
      for (final MapEntry(:key, :value) in _trusted.entries) '$key $value',
    ]);
  }
}

String fingerprintOf(X509Certificate certificate) =>
    sha256.convert(certificate.der).toString();

/// `AB:CD:…` as browsers and DSM show it.
String formatFingerprint(String hex) =>
    [for (var i = 0; i < hex.length; i += 2) hex.substring(i, i + 2)]
        .join(':')
        .toUpperCase();

/// Set in `main` once loaded.
final certificateTrustProvider = Provider<CertificateTrust>(
  (ref) => throw UnimplementedError('Override in main'),
);
