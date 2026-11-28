import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../services/error_text.dart';
import '../state/upload_queue.dart';
import '../widgets/queued_photo_tile.dart';

/// Photos not uploaded yet - to try again or to drop.
class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final photos = ref.watch(uploadQueueProvider).value ?? const [];
    final queue = ref.read(uploadQueueProvider.notifier);
    final isRunning = photos.any((photo) => photo.isUploading);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.queueTitle)),
      body: SafeArea(
        child: photos.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(l10n.queueEmpty, textAlign: TextAlign.center),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        for (final photo in photos)
                          QueuedPhotoTile(
                            key: ValueKey(photo.id),
                            path: photo.path,
                            name: '${photo.name} · ${photo.album.name}',
                            photo: photo,
                            onRemove: photo.isUploading
                                ? null
                                : () => queue.remove(photo.id),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      onPressed: isRunning
                          ? null
                          : () => queue.upload(uploadTexts(l10n)),
                      icon: const Icon(Icons.cloud_upload),
                      label: Text(l10n.uploadAll(photos.length)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
