// Store screenshots - not part of the normal test run.
//
// Renders the real screens with a mocked Synology and the painted sample
// photos (tool/make_sample_photos.py) at the pixel sizes the stores want:
//
//   python3 tool/make_sample_photos.py
//   flutter test test/screenshots/store_screenshots_test.dart --dart-define=RENDER_SCREENSHOTS=true
//
// Writes screenshots/raw/<lang>/<platform>/<screen>.png (not committed);
// tool/compose_store_screenshots.py frames them for the stores.
//
// Decoding images and capturing the screen does real async work, which
// never finishes under the test's fake async - hence [_settle] and the
// capture in `runAsync`.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:file/local.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:photoframe_client/l10n/app_localizations.dart';
import 'package:photoframe_client/models/photos.dart';
import 'package:photoframe_client/screens/album_picker_screen.dart';
import 'package:photoframe_client/screens/album_screen.dart';
import 'package:photoframe_client/screens/login_screen.dart';
import 'package:photoframe_client/screens/upload_screen.dart';
import 'package:photoframe_client/services/synology_photos_client.dart';
import 'package:photoframe_client/state/account.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _render = bool.fromEnvironment('RENDER_SCREENSHOTS');

final _photosDir = Directory('screenshots/photos');
final _rawDir = Directory('screenshots/raw');

class _MockClient extends Mock implements SynologyPhotosClient {}

/// One store size: pixels, and the device pixel ratio to get there. The top
/// [safeArea] (share of the width) stays blank for the notch or camera the
/// compose script draws - keep in sync with tool/compose_store_screenshots.py.
class _Target {
  const _Target(this.dir, this.size, this.ratio, {this.safeArea = 0.09});

  final String dir;
  final Size size;
  final double ratio;
  final double safeArea;
}

const _targets = [
  // iPhone 6.9" (1320x2868) - App Store Connect's required phone size.
  _Target('ios', Size(1320, 2868), 3),
  // iPad 13" portrait - required, as the app runs on iPads.
  _Target('ios-ipad13', Size(2064, 2752), 2, safeArea: 0.025),
  // Google Play phone.
  _Target('android', Size(1080, 2400), 2.5),
];

const _texts = {
  'de': (
    album: 'FotoFrame',
    user: 'anna',
    albums: ['FotoFrame', 'Urlaub 2026', 'Garten', 'Familie'],
  ),
  'en': (
    album: 'FotoFrame',
    user: 'anna',
    albums: ['FotoFrame', 'Holiday 2026', 'Garden', 'Family'],
  ),
};

/// The sample photos, by unit id.
late List<File> _photoFiles;

/// Serves the album's thumbnails from the sample photos instead of the NAS.
class _LocalCacheManager extends Fake implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    final id = int.parse(Uri.parse(url).queryParameters['id']!);
    final file = const LocalFileSystem().file(_photoFiles[id].path);
    return Stream.value(FileInfo(file, FileSource.Cache, DateTime(2100), url));
  }
}

class _Account extends AccountNotifier {
  _Account(this.account);

  final Account account;

  @override
  Future<Account?> build() async => account;
}

/// Lets real image decoding finish, then repaints - a few rounds, as one
/// decoded image can start the next (the crop editor, the face finder).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    // Not pumpAndSettle: a spinner may still turn somewhere.
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    throw StateError('FLUTTER_ROOT not set - run through `flutter test`');
  }
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) =>
      File('$fonts/$name').readAsBytes().then(ByteData.sublistView);
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(read('Roboto-$weight.ttf'));
  }
  await roboto.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(read('MaterialIcons-Regular.otf'))).load();
}

void main() {
  late _MockClient client;
  late Account account;
  late List<AlbumPhoto> photos;
  var lang = 'de';

  setUpAll(() async {
    if (!_render) return;
    final files = _photosDir.listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    // Mixed, so the grid doesn't show the same scene side by side.
    _photoFiles = [
      for (var i = 0; i < files.length; i++) files[(i * 7) % files.length],
    ];
    if (_photoFiles.isEmpty) {
      throw StateError('No sample photos - run tool/make_sample_photos.py');
    }
    await _loadFonts();
    CachedNetworkImageProvider.defaultCacheManager = _LocalCacheManager();
    registerFallbackValue(
      const AlbumPhoto(id: 0, unitId: 0, cacheKey: '', filename: ''),
    );
    registerFallbackValue(const PhotoAlbum(id: 0, name: '', itemCount: 0));
    // ML Kit has no plugin here: no faces found.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('google_mlkit_face_detector'),
          (call) async => call.method == 'vision#startFaceDetector' ? [] : null,
        );
  });

  void setUpData() {
    final texts = _texts[lang]!;
    SharedPreferences.setMockInitialValues({
      'server_url': 'https://nas.example.com:5001',
      'user': texts.user,
    });
    account = Account(
      serverUrl: 'https://nas.example.com:5001',
      user: texts.user,
      password: 'secret',
      album: PhotoAlbum(id: 1, name: texts.album, itemCount: 0),
    );
    const crops = [
      '[rahmen 0.1000 0.0500 0.9000 0.8000]',
      '[rahmen ganz]',
      '',
      '[rahmen 0.0000 0.2000 1.0000 0.6000]',
    ];
    photos = [
      for (final (i, file) in _photoFiles.indexed)
        AlbumPhoto(
          id: i,
          unitId: i,
          cacheKey: 'k$i',
          filename: file.uri.pathSegments.last,
          description: crops[i % crops.length],
        ),
    ];
    client = _MockClient();
    when(
      () => client.thumbnailUrl(
        any(),
        size: any(named: 'size'),
        album: any(named: 'album'),
      ),
    ).thenAnswer((invocation) {
      final photo = invocation.positionalArguments.first as AlbumPhoto;
      final size = invocation.namedArguments[#size];
      return 'https://nas.example.com/thumb?id=${photo.unitId}&size=$size';
    });
    when(() => client.listAlbums()).thenAnswer(
      (_) async => [
        for (final (i, name) in texts.albums.indexed)
          PhotoAlbum(
            id: i + 1,
            name: name,
            itemCount: [48, 132, 27, 64][i],
            passphrase: i == 3 ? 'shared' : '',
          ),
      ],
    );
  }

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget screen, {
    Future<void> Function(WidgetTester tester)? then,
  }) async {
    for (final language in _texts.keys) {
      lang = language;
      for (final target in _targets) {
        setUpData();
        debugDisableShadows = false;
        tester.view
          ..physicalSize = target.size
          ..devicePixelRatio = target.ratio
          ..padding = FakeViewPadding(top: target.size.width * target.safeArea);
        final container = ProviderContainer(
          overrides: [
            accountProvider.overrideWith(() => _Account(account)),
            clientProvider.overrideWithValue(client),
            albumPhotosProvider.overrideWith((ref) async => photos),
          ],
        );
        final boundary = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(
                  colorSchemeSeed: Colors.teal,
                  useMaterial3: true,
                  fontFamily: 'Roboto',
                ),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: Locale(lang),
                home: screen,
              ),
            ),
          ),
        );
        await _settle(tester);
        if (then != null) {
          await then(tester);
          await _settle(tester);
        }
        await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: target.ratio);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final dir = Directory('${_rawDir.path}/$lang/${target.dir}')
            ..createSync(recursive: true);
          File('${dir.path}/$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
        });
        // Disposes the screen (and its face finder) before the next size.
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        debugDisableShadows = true;
      }
    }
    tester.view.reset();
  }

  /// The upload screen with three picked photos, [first] the one shown.
  UploadScreen upload(String first) => UploadScreen(
    files: [
      for (final name in [first, 'meadow_2', 'dunes_2'])
        XFile(_photoFiles.firstWhere((f) => f.path.contains(name)).path),
    ],
  );

  testWidgets('album', skip: !_render, (tester) async {
    await shoot(tester, '1_album', const AlbumScreen());
  });

  testWidgets('crop', skip: !_render, (tester) async {
    await shoot(tester, '2_crop', upload('alpine_1'));
  });

  testWidgets('whole', skip: !_render, (tester) async {
    await shoot(
      tester,
      '3_whole',
      upload('lake_1'),
      then: (tester) async {
        await tester.tap(find.byIcon(Icons.fit_screen));
      },
    );
  });

  testWidgets('albums', skip: !_render, (tester) async {
    await shoot(tester, '4_albums', const AlbumPickerScreen());
  });

  testWidgets('login', skip: !_render, (tester) async {
    await shoot(tester, '5_login', const LoginScreen());
  });
}
