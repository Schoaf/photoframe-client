import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../models/frame_crop.dart';
import '../services/diagnostic_log.dart';
import '../services/error_text.dart';
import '../services/image_size.dart';
import '../state/account.dart';
import '../widgets/crop_mode_switch.dart';
import '../widgets/frame_crop_editor.dart';

enum _Status { waiting, uploading, done, failed }

/// Picked photos, one page each to set its crop, then all uploaded into
/// the album.
class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key, required this.files});

  final List<XFile> files;

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _pages = PageController();
  late final _previews = [
    for (final file in widget.files) previewOf(FileImage(File(file.path))),
  ];
  late final _crops = List<FrameCrop?>.filled(widget.files.length, null);
  late final _status = List.filled(widget.files.length, _Status.waiting);
  late final _progress = List.filled(widget.files.length, 0.0);

  /// Why a photo failed: the step and the error, shown on a tap.
  late final _errors = List<(String, Object)?>.filled(
    widget.files.length,
    null,
  );

  /// The last section per photo, so switching to "whole" and back keeps it.
  late final _lastPart = List<FrameCrop?>.filled(widget.files.length, null);
  int _page = 0;
  bool _hasStarted = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _isRunning => _status.contains(_Status.uploading);

  Future<void> _upload() async {
    final client = ref.read(clientProvider);
    final account = ref.read(accountProvider).value;
    if (client == null || account == null) return;
    setState(() => _hasStarted = true);
    final l10n = AppLocalizations.of(context);
    for (var i = 0; i < widget.files.length; i++) {
      if (_status[i] == _Status.done) continue;
      setState(() {
        _status[i] = _Status.uploading;
        _progress[i] = 0;
        _errors[i] = null;
      });
      var step = l10n.stepUpload;
      try {
        final file = widget.files[i];
        final crop = _crops[i] ?? await _initialCrop(i);
        final id = await client.upload(
          await file.readAsBytes(),
          file.name,
          onProgress: (share) {
            if (mounted) setState(() => _progress[i] = share);
          },
        );
        step = l10n.stepAddToAlbum;
        await client.addToAlbum(account.album, [id]);
        step = l10n.stepSaveCrop;
        await client.setDescription(id, crop.writeInto(null));
        _status[i] = _Status.done;
      } catch (error, stackTrace) {
        // Anything - a photo must never stay "uploading".
        DiagnosticLog.instance.error('upload: $step', error, stackTrace);
        _status[i] = _Status.failed;
        _errors[i] = (step, error);
      }
      if (mounted) setState(() {});
    }
    ref.invalidate(albumPhotosProvider);
  }

  /// For a photo never looked at: the default section.
  Future<FrameCrop> _initialCrop(int index) async {
    final size = await imageSize(previewOf(_previews[index], edge: 64));
    return FrameCrop.initial(size.width, size.height);
  }

  Future<bool> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.discardTitle),
            content: Text(l10n.discardText),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.keepEditing),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.discard),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = widget.files.length;
    return PopScope(
      canPop: _hasStarted && !_isRunning,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _isRunning) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _hasStarted ? l10n.uploading : l10n.photoOf(_page + 1, count),
          ),
          actions: [
            if (!_hasStarted && count > 1) ...[
              IconButton(
                tooltip: l10n.previousPhoto,
                icon: const Icon(Icons.chevron_left),
                onPressed: _page == 0 ? null : () => _turnTo(_page - 1),
              ),
              IconButton(
                tooltip: l10n.nextPhoto,
                icon: const Icon(Icons.chevron_right),
                onPressed: _page == count - 1 ? null : () => _turnTo(_page + 1),
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: _hasStarted ? _progressList(l10n) : _editor(l10n),
        ),
      ),
    );
  }

  void _turnTo(int page) => _pages.animateToPage(
    page,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  Widget _editor(AppLocalizations l10n) {
    final count = widget.files.length;
    final crop = _crops[_page];
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pages,
            // Swiping would take the gestures from zooming and moving the
            // photo - the arrows in the app bar turn the page instead.
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FrameCropEditor(
                  image: _previews[index],
                  crop: _crops[index],
                  onChanged: (crop) => setState(() {
                    _crops[index] = crop;
                    if (!crop.isWhole) _lastPart[index] = crop;
                  }),
                ),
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
                () => _crops[_page] = isWhole
                    ? const FrameCrop.whole()
                    : _lastPart[_page],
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
              FilledButton.icon(
                onPressed: _upload,
                icon: const Icon(Icons.cloud_upload),
                label: Text(l10n.uploadAll(count)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showError(int index) {
    final l10n = AppLocalizations.of(context);
    final (step, error) = _errors[index]!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.uploadErrorTitle(step)),
        content: SelectableText(errorText(l10n, error)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.done),
          ),
        ],
      ),
    );
  }

  Widget _progressList(AppLocalizations l10n) {
    final done = _status.where((status) => status == _Status.done).length;
    final failed = _status.where((status) => status == _Status.failed).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: widget.files.length,
            itemBuilder: (context, index) => ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image(
                  image: previewOf(_previews[index], edge: 160),
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                ),
              ),
              title: Text(widget.files[index].name),
              onTap: _errors[index] == null ? null : () => _showError(index),
              subtitle: _status[index] == _Status.uploading
                  ? LinearProgressIndicator(value: _progress[index])
                  : null,
              trailing: switch (_status[index]) {
                _Status.waiting => const Icon(Icons.schedule),
                _Status.uploading => null,
                _Status.done => const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                _Status.failed => Icon(
                  Icons.error,
                  color: Theme.of(context).colorScheme.error,
                ),
              },
            ),
          ),
        ),
        if (!_isRunning)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  [
                    l10n.uploadDone(done),
                    if (failed > 0) l10n.uploadFailed(failed),
                  ].join(' · '),
                  textAlign: TextAlign.center,
                ),
                if (failed > 0)
                  OutlinedButton(onPressed: _upload, child: Text(l10n.retry)),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.done),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
