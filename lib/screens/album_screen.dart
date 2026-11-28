import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../models/photos.dart';
import '../state/account.dart';
import 'edit_crop_screen.dart';
import 'upload_screen.dart';

/// The album's photos; a tap changes one's crop, the button adds new ones.
class AlbumScreen extends ConsumerWidget {
  const AlbumScreen({super.key});

  Future<void> _addPhotos(BuildContext context) async {
    final files = await ImagePicker().pickMultiImage(requestFullMetadata: true);
    if (files.isEmpty || !context.mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => UploadScreen(files: files)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final account = ref.watch(accountProvider).value;
    final photos = ref.watch(albumPhotosProvider);
    final client = ref.watch(clientProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(account?.album.name ?? ''),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(albumPhotosProvider),
          ),
          PopupMenuButton<VoidCallback>(
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: () => ref.read(accountProvider.notifier).logout(),
                child: Text(l10n.changeAlbum),
              ),
              PopupMenuItem(
                value: () => ref.read(accountProvider.notifier).logout(),
                child: Text(l10n.logout),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addPhotos(context),
        icon: const Icon(Icons.add_photo_alternate),
        label: Text(l10n.addPhotos),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(albumPhotosProvider.future),
        child: switch (photos) {
          AsyncData(value: final list) when list.isEmpty => ListView(
            padding: const EdgeInsets.all(32),
            children: [Text(l10n.emptyAlbum, textAlign: TextAlign.center)],
          ),
          AsyncData(value: final list) => GridView.builder(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 96),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 160,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: list.length,
            itemBuilder: (context, index) => _Tile(
              photo: list[index],
              url: client?.thumbnailUrl(
                list[index],
                size: 'sm',
                album: account?.album,
              ),
            ),
          ),
          AsyncError(:final error) => ListView(
            padding: const EdgeInsets.all(32),
            children: [
              Text(l10n.loadFailed('$error'), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Center(
                child: OutlinedButton(
                  onPressed: () => ref.invalidate(albumPhotosProvider),
                  child: Text(l10n.retry),
                ),
              ),
            ],
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.photo, required this.url});

  final AlbumPhoto photo;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final crop = photo.crop;
    final url = this.url;
    return GestureDetector(
      onTap: photo.isVideo
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EditCropScreen(photo: photo),
              ),
            ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url != null)
            CachedNetworkImage(
              imageUrl: url,
              cacheKey: '${photo.unitId}_${photo.cacheKey}_sm',
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => const ColoredBox(color: Colors.black12),
            ),
          Positioned(
            right: 4,
            bottom: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  photo.isVideo
                      ? Icons.videocam
                      : crop == null
                      ? Icons.crop_free
                      : crop.isWhole
                      ? Icons.fit_screen
                      : Icons.crop,
                  size: 16,
                  color: crop == null && !photo.isVideo
                      ? Colors.white54
                      : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
