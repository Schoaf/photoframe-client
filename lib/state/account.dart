import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/photos.dart';
import '../services/synology_photos_client.dart';

/// The Synology login and the album photos go into. The password stays in
/// the platform's secure storage.
class Account {
  const Account({
    required this.serverUrl,
    required this.user,
    required this.password,
    required this.album,
  });

  final String serverUrl;
  final String user;
  final String password;
  final PhotoAlbum album;
}

const _secureStorage = FlutterSecureStorage();

class AccountNotifier extends AsyncNotifier<Account?> {
  static const _serverKey = 'server_url';
  static const _userKey = 'user';
  static const _passwordKey = 'password';
  static const _albumIdKey = 'album_id';
  static const _albumNameKey = 'album_name';
  static const _passphraseKey = 'album_passphrase';

  @override
  Future<Account?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final server = prefs.getString(_serverKey);
    final user = prefs.getString(_userKey);
    final albumId = prefs.getInt(_albumIdKey);
    final password = await _secureStorage.read(key: _passwordKey);
    if (server == null || user == null || albumId == null || password == null) {
      return null;
    }
    return Account(
      serverUrl: server,
      user: user,
      password: password,
      album: PhotoAlbum(
        id: albumId,
        name: prefs.getString(_albumNameKey) ?? '',
        itemCount: 0,
        passphrase: prefs.getString(_passphraseKey) ?? '',
      ),
    );
  }

  Future<void> save(Account account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverKey, account.serverUrl);
    await prefs.setString(_userKey, account.user);
    await prefs.setInt(_albumIdKey, account.album.id);
    await prefs.setString(_albumNameKey, account.album.name);
    await prefs.setString(_passphraseKey, account.album.passphrase);
    await _secureStorage.write(key: _passwordKey, value: account.password);
    state = AsyncData(account);
  }

  Future<void> changeAlbum(PhotoAlbum album) async {
    final account = state.value;
    if (account == null) return;
    await save(
      Account(
        serverUrl: account.serverUrl,
        user: account.user,
        password: account.password,
        album: album,
      ),
    );
  }

  /// Keeps server and user for the next login.
  Future<void> logout() async {
    await ref.read(clientProvider)?.logout();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_albumIdKey);
    await _secureStorage.delete(key: _passwordKey);
    state = const AsyncData(null);
  }

  /// Server and user of the last login, to fill in the login form.
  static Future<(String, String)> lastLogin() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_serverKey) ?? '', prefs.getString(_userKey) ?? '');
  }
}

final accountProvider = AsyncNotifierProvider<AccountNotifier, Account?>(
  AccountNotifier.new,
);

/// One client per login, so its session is reused.
final clientProvider = Provider<SynologyPhotosClient?>((ref) {
  final account = ref.watch(accountProvider).value;
  if (account == null) return null;
  return SynologyPhotosClient(
    baseUrl: account.serverUrl,
    user: account.user,
    password: account.password,
  );
});

/// The album's photos, newest first.
final albumPhotosProvider = FutureProvider<List<AlbumPhoto>>((ref) async {
  final client = ref.watch(clientProvider);
  final account = ref.watch(accountProvider).value;
  if (client == null || account == null) return const [];
  return client.listPhotos(account.album);
});
