# PhotoFrame Client

Puts photos from your phone into the album that the [PhotoFrame](https://github.com/Schoaf/photoframe) tablet shows, and sets which part of each photo the frame shows. Runs on iOS and Android.

The photos go into an album in Synology Photos on your own Synology NAS. Nothing passes through a cloud or reaches the developer ([privacy policy](PRIVACY.md)).

## What it does

- **Album:** Shows the frame's album. A tap on a photo changes its part or takes it out of the album; the photo stays on the Synology.
- **Add photos:** Pick photos from the phone's library, set each one's part and upload them all.
- **Part or whole photo:** The frame shows a 16:10 window. You move and zoom the photo inside it, or choose the whole photo, which the frame shows on a blurred copy of itself.
- **Faces:** The part centres itself on the faces in the photo. Detection runs on the phone (Google ML Kit).
- **Queue:** Photos that couldn't be uploaded wait in the profile, to try again later.
- **Albums:** Your own albums and albums shared with you. The one called "FotoFrame" is suggested.
- **Self-signed certificates:** A Synology with its own certificate works once you trust its fingerprint.
- **Lock:** Optionally with Face ID or fingerprint.
- **Diagnostic log:** Optional, without photos, passwords or session data. You send it yourself through the share sheet.

## Setup

1. In Synology Photos, create an album for the frame (e.g. "FotoFrame") and share it with the user who uploads, with the right to upload.
2. The user needs an account without two-factor sign-in.
3. In the app, enter the Synology's address (e.g. `https://nas.example.com:5001`), user and password, then choose the album.

## How the frame learns the part

The app writes the part into the photo's description in Synology Photos, which the frame reads:

- `[rahmen 0.1000 0.0500 0.9000 0.8000]`: left, top, right and bottom of the part, as fractions of the photo's width and height.
- `[rahmen ganz]`: the whole photo.

Anything else in the description stays.

## Development

Flutter with Riverpod and Dio; texts in German and English (`lib/l10n`).

```sh
flutter test
flutter analyze
```

### Releases

- **Push to `master`:** builds and uploads to TestFlight (`deploy-ios.yml`) and Google Play internal testing (`deploy-android.yml`). The build number is 100 + the run number.
- **Tag `vX.Y.Z`:** `store.yml` renders the store screenshots, uploads them with the texts from `fastlane/metadata`, submits the tagged commit's TestFlight build for review and promotes its internal-testing build to production. Set the version in `pubspec.yaml` and, from the second version on, the release notes in `fastlane/metadata/ios/*/release_notes.txt` first (Apple takes none for the first version; they also become the Play changelog).

### Store screenshots

Rendered from the real screens with a mocked Synology and painted sample photos, so no real photos end up in the stores:

```sh
python3 tool/make_sample_photos.py
flutter test test/screenshots/store_screenshots_test.dart --dart-define=RENDER_SCREENSHOTS=true
python3 tool/compose_store_screenshots.py
python3 tool/compose_store_banner.py   # Google Play feature graphic
python3 tool/prepare_store_uploads.py  # into the fastlane folders
```

The results land in `screenshots/` and `fastlane/` and aren't committed. The compose scripts need Pillow.

## Trademarks

Synology and Synology Photos are trademarks of Synology Inc. This app is not a Synology product.
