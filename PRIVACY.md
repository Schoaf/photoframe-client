# Privacy Policy – PhotoFrame Client

**Last updated: 2026-12-01**

PhotoFrame Client puts photos from your phone into an album in Synology Photos on your own Synology NAS, which the PhotoFrame tablet app shows. It has no backend of its own and runs no analytics or advertising. It does not send any data to the developer or to any third party.

## How the app handles data

The app exchanges data only with the Synology NAS you sign in to. Your photos, the album and your account are stored on that NAS, under the control of whoever runs it.

**The developer has no access to your NAS or its data.**

## What stays on your device

- **Sign-in:** The password is kept in the operating system's secure storage (iOS Keychain / Android Keystore); the NAS address, user name and chosen album in the app's settings. They go only to your NAS.
- **Photo library:** Only the photos you pick are read, and only to upload them to your NAS.
- **Face detection:** To place the part of a photo the frame shows, the app finds faces with Google ML Kit's on-device face detection. The detection runs on your phone. No photos or face data leave the device for it. ML Kit may send anonymous usage and performance statistics to Google (see Google's ML Kit terms).
- **Certificate:** If your NAS uses a self-signed certificate and you trust it, its fingerprint is stored on the device.
- **Biometric lock (optional):** Only the setting is stored. Face ID and fingerprint data stay with the operating system and never reach the app.
- **Upload queue:** Photos that could not be uploaded wait on the device until they are sent or removed.
- **Diagnostic log (optional):** When switched on, it records errors and connections, without photos, passwords or session data. It stays on the device until you send it yourself through the share sheet. Switching it off deletes it.

## Third-party services

The app contains no analytics, advertising or crash-reporting SDKs. The only third-party SDK that may contact its provider is Google ML Kit (face detection, see above).

## Children's privacy

The app is not directed at children. It collects no data itself.

## Changes to this policy

Updated versions are published at the same URL with a new date.

## Contact

Open an issue at [github.com/Schoaf/photoframe-client](https://github.com/Schoaf/photoframe-client).
