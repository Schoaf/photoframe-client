import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/frame_crop.dart';
import '../models/photos.dart';
import '../state/account.dart';
import '../widgets/crop_mode_switch.dart';
import '../widgets/frame_crop_editor.dart';

/// Changes the crop of a photo already in the album, or takes it out.
class EditCropScreen extends ConsumerStatefulWidget {
  const EditCropScreen({super.key, required this.photo});

  final AlbumPhoto photo;

  @override
  ConsumerState<EditCropScreen> createState() => _EditCropScreenState();
}

class _EditCropScreenState extends ConsumerState<EditCropScreen> {
  late FrameCrop? _crop = widget.photo.crop;
  late FrameCrop? _lastPart = _crop?.isWhole ?? true ? null : _crop;
  bool _isBusy = false;

  Future<void> _save() async {
    final client = ref.read(clientProvider);
    final crop = _crop;
    if (client == null || crop == null) return;
    setState(() => _isBusy = true);
    try {
      await client.setDescription(
        widget.photo.id,
        crop.writeInto(widget.photo.description),
      );
      ref.invalidate(albumPhotosProvider);
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (e) {
      _showError(e);
    }
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.removeFromAlbum),
        content: Text(l10n.removeFromAlbumConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (isConfirmed != true || !mounted) return;
    final client = ref.read(clientProvider);
    final account = ref.read(accountProvider).value;
    if (client == null || account == null) return;
    setState(() => _isBusy = true);
    try {
      await client.removeFromAlbum(account.album, [widget.photo.id]);
      ref.invalidate(albumPhotosProvider);
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (e) {
      _showError(e);
    }
  }

  void _showError(Exception error) {
    if (!mounted) return;
    setState(() => _isBusy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).loadFailed('$error')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final client = ref.watch(clientProvider);
    final album = ref.watch(accountProvider).value?.album;
    final crop = _crop;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.photo.filename),
        actions: [
          IconButton(
            tooltip: l10n.removeFromAlbum,
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: _isBusy ? null : _remove,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: client == null
                      ? null
                      : FrameCropEditor(
                          image: CachedNetworkImageProvider(
                            client.thumbnailUrl(
                              widget.photo,
                              size: 'xl',
                              album: album,
                            ),
                            cacheKey:
                                '${widget.photo.unitId}_${widget.photo.cacheKey}_xl',
                          ),
                          crop: crop,
                          onChanged: (crop) => setState(() {
                            _crop = crop;
                            if (!crop.isWhole) _lastPart = crop;
                          }),
                        ),
                ),
              ),
            ),
            if (crop != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: CropModeSwitch(
                  isWhole: crop.isWhole,
                  onChanged: (isWhole) => setState(
                    () => _crop = isWhole ? const FrameCrop.whole() : _lastPart,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    crop?.isWhole ?? false ? l10n.wholeHint : l10n.cropHint,
                    textAlign: TextAlign.center,
                  ),
                  FilledButton(
                    onPressed: _isBusy || crop == null ? null : _save,
                    child: Text(l10n.save),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
