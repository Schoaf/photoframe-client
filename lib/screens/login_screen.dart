import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/photos.dart';
import '../services/certificate_trust.dart';
import '../services/synology_photos_client.dart';
import '../state/account.dart';
import '../widgets/diagnostic_log_settings.dart';

/// The album the frame shows is usually called this - preselected.
const _frameAlbumName = 'FotoFrame';

/// Synology address, user and password, then the album.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _server = TextEditingController();
  final _user = TextEditingController();
  final _password = TextEditingController();
  bool _isBusy = false;
  String? _error;
  List<PhotoAlbum>? _albums;
  SynologyPhotosClient? _client;

  @override
  void initState() {
    super.initState();
    AccountNotifier.lastLogin().then((last) {
      if (!mounted) return;
      final (server, user) = last;
      if (_server.text.isEmpty) _server.text = server;
      if (_user.text.isEmpty) _user.text = user;
    });
  }

  @override
  void dispose() {
    _server.dispose();
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _serverUrl {
    final text = _server.text.trim();
    return text.contains('://') ? text : 'https://$text';
  }

  Future<void> _login() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final client = SynologyPhotosClient(
      baseUrl: _serverUrl,
      user: _user.text.trim(),
      password: _password.text,
    );
    String? error;
    List<PhotoAlbum>? albums;
    try {
      await client.login();
      albums = await client.listAlbums();
    } on SynologyException catch (e) {
      error = e.isWrongPassword
          ? l10n.loginWrongPassword
          : e.isTwoFactorRequired
          ? l10n.loginTwoFactor
          : e.isPermissionDenied
          ? l10n.loginNotAllowed
          : l10n.errorCode(e.code);
    } on DioException {
      error = l10n.loginUnreachable;
    } on FormatException {
      error = l10n.loginUnreachable;
    }
    if (!mounted) return;
    final host = Uri.tryParse(_serverUrl)?.host ?? '';
    final certificate = ref.read(certificateTrustProvider).rejectedFor(host);
    if (albums == null && certificate != null) {
      setState(() => _isBusy = false);
      if (await _askToTrust(host, certificate)) return _login();
      return;
    }
    TextInput.finishAutofillContext(shouldSave: albums != null);
    setState(() {
      _isBusy = false;
      _error = error;
      _albums = albums;
      _client = client;
    });
  }

  /// A self-signed certificate: trust it from now on if the user says so.
  Future<bool> _askToTrust(String host, X509Certificate certificate) async {
    final l10n = AppLocalizations.of(context);
    final isTrusted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.certificateTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text(l10n.certificateText(host)),
              Text(l10n.certificateIssuedTo(certificate.subject)),
              SelectableText(
                formatFingerprint(fingerprintOf(certificate)),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.certificateTrust),
          ),
        ],
      ),
    );
    if (isTrusted != true) return false;
    await ref.read(certificateTrustProvider).trust(host, certificate);
    return true;
  }

  Future<void> _choose(PhotoAlbum album) async {
    await _client?.logout();
    await ref
        .read(accountProvider.notifier)
        .save(
          Account(
            serverUrl: _serverUrl,
            user: _user.text.trim(),
            password: _password.text,
            album: album,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final albums = _albums;
    return Scaffold(
      appBar: AppBar(
        title: Text(albums == null ? l10n.loginTitle : l10n.chooseAlbum),
        leading: albums == null
            ? null
            : BackButton(onPressed: () => setState(() => _albums = null)),
      ),
      body: SafeArea(
        child: albums == null ? _form(l10n) : _albumList(l10n, albums),
      ),
    );
  }

  Widget _form(AppLocalizations l10n) => AutofillGroup(
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(l10n.loginHint),
        const SizedBox(height: 24),
        TextField(
          controller: _server,
          decoration: InputDecoration(
            labelText: l10n.serverUrl,
            hintText: l10n.serverUrlHint,
          ),
          keyboardType: TextInputType.url,
          autocorrect: false,
          autofillHints: const [AutofillHints.url],
          textInputAction: TextInputAction.next,
        ),
        TextField(
          controller: _user,
          decoration: InputDecoration(labelText: l10n.user),
          autocorrect: false,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
        ),
        TextField(
          controller: _password,
          decoration: InputDecoration(labelText: l10n.password),
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _isBusy ? null : _login(),
        ),
        const SizedBox(height: 24),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        FilledButton(
          onPressed: _isBusy ? null : _login,
          child: _isBusy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.login),
        ),
        const SizedBox(height: 24),
        // A failing login is when the log is needed most.
        DiagnosticLogSettings(serverUrl: _serverUrl),
      ],
    ),
  );

  Widget _albumList(AppLocalizations l10n, List<PhotoAlbum> albums) {
    if (albums.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l10n.noAlbums),
      );
    }
    final sorted = [...albums]
      ..sort((a, b) {
        final isFrameA = a.name == _frameAlbumName ? 0 : 1;
        final isFrameB = b.name == _frameAlbumName ? 0 : 1;
        return isFrameA != isFrameB
            ? isFrameA - isFrameB
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return ListView(
      children: [
        for (final album in sorted)
          ListTile(
            leading: Icon(
              album.isShared ? Icons.folder_shared : Icons.photo_album,
            ),
            title: Text(album.name),
            subtitle: Text(
              [
                l10n.photoCount(album.itemCount),
                if (album.isShared) l10n.sharedAlbum,
              ].join(' · '),
            ),
            selected: album.name == _frameAlbumName,
            onTap: () => _choose(album),
          ),
      ],
    );
  }
}
