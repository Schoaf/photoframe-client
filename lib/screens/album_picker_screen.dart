import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/photos.dart';
import '../services/error_text.dart';
import '../state/account.dart';
import '../widgets/album_list.dart';

/// Another album for the frame, with the same login.
class AlbumPickerScreen extends ConsumerStatefulWidget {
  const AlbumPickerScreen({super.key});

  @override
  ConsumerState<AlbumPickerScreen> createState() => _AlbumPickerScreenState();
}

class _AlbumPickerScreenState extends ConsumerState<AlbumPickerScreen> {
  late Future<List<PhotoAlbum>> _albums = _load();

  Future<List<PhotoAlbum>> _load() async {
    final client = ref.read(clientProvider);
    return client == null ? const [] : client.listAlbums();
  }

  Future<void> _choose(PhotoAlbum album) async {
    await ref.read(accountProvider.notifier).changeAlbum(album);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(accountProvider).value?.album;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.chooseAlbum)),
      body: SafeArea(
        child: FutureBuilder(
          future: _albums,
          builder: (context, snapshot) => switch (snapshot) {
            AsyncSnapshot(:final data?) => AlbumList(
              albums: data,
              selected: current,
              onChoose: _choose,
            ),
            AsyncSnapshot(:final error?) => ListView(
              padding: const EdgeInsets.all(32),
              children: [
                Text(
                  l10n.loadFailed(errorText(l10n, error)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Center(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _albums = _load()),
                    child: Text(l10n.retry),
                  ),
                ),
              ],
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}
