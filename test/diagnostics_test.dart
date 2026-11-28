import 'package:flutter_test/flutter_test.dart';
import 'package:photoframe_client/l10n/app_localizations_de.dart';
import 'package:photoframe_client/services/diagnostic_log.dart';
import 'package:photoframe_client/services/error_text.dart';
import 'package:photoframe_client/services/synology_photos_client.dart';

void main() {
  test('a logged URL keeps the API names but no password or session', () {
    final url = DiagnosticLog.describeUrl(
      Uri.parse(
        'https://nas.example.com/webapi/entry.cgi?api=SYNO.API.Auth'
        '&method=login&version=6&account=anna&passwd=secret&_sid=abc',
      ),
    );
    expect(url, contains('api=SYNO.API.Auth'));
    expect(url, contains('method=login'));
    expect(url, isNot(contains('secret')));
    expect(url, isNot(contains('abc')));
    expect(url, isNot(contains('anna')));
  });

  test('a Synology error is named with its code', () {
    final l10n = AppLocalizationsDe();
    expect(errorText(l10n, SynologyException(105)), contains('105'));
    expect(errorText(l10n, SynologyException(1803)), contains('1803'));
  });
}
