import 'dart:io';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/image_size.dart';
import '../state/upload_queue.dart';

/// A photo in the upload queue - or, with [photo] null, one that is done.
/// A tap on a failed one shows why.
class QueuedPhotoTile extends StatelessWidget {
  const QueuedPhotoTile({
    super.key,
    required this.path,
    required this.name,
    required this.photo,
    this.onRemove,
  });

  final String path;
  final String name;
  final QueuedPhoto? photo;
  final VoidCallback? onRemove;

  void _showError(BuildContext context, QueuedPhoto photo) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.uploadErrorTitle(photo.failedStep ?? '')),
        content: SelectableText(photo.error ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.done),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image(
          image: previewOf(FileImage(File(path)), edge: 160),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              const SizedBox.square(dimension: 56, child: Icon(Icons.photo)),
        ),
      ),
      title: Text(name),
      subtitle: switch (photo) {
        QueuedPhoto(:final progress?) => LinearProgressIndicator(
          value: progress,
        ),
        QueuedPhoto(:final error?) => Text(
          error,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.error),
        ),
        _ => null,
      },
      onTap: photo != null && photo.hasFailed
          ? () => _showError(context, photo)
          : null,
      trailing: switch (photo) {
        null => const Icon(Icons.check_circle, color: Colors.green),
        QueuedPhoto(isUploading: true) => null,
        QueuedPhoto(hasFailed: true) when onRemove == null => Icon(
          Icons.error,
          color: colors.error,
        ),
        _ when onRemove != null => IconButton(
          tooltip: AppLocalizations.of(context).removeFromQueue,
          icon: const Icon(Icons.delete_outline),
          onPressed: onRemove,
        ),
        _ => const Icon(Icons.schedule),
      },
    );
  }
}
