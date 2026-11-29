import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../models/frame_crop.dart';
import '../services/error_text.dart';
import '../services/face_finder.dart';
import '../services/image_size.dart';
import '../state/account.dart';
import '../state/upload_queue.dart';
import '../widgets/crop_mode_switch.dart';
import '../widgets/frame_crop_editor.dart';
import '../widgets/queued_photo_tile.dart';

/// Picked photos, one page each to set its crop, then all put into the
/// upload queue and uploaded into the album. What fails stays in the queue
/// (see the profile) for another try later.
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

  /// Whether the user changed a photo's part - then the faces don't move
  /// it any more.
  late final _isEdited = List.filled(widget.files.length, false);
  final _faceFinder = FaceFinder();
  late final _found = List<Future<FoundFaces?>?>.filled(
    widget.files.length,
    null,
  );

  /// The faces found per photo, framed in the editor.
  late final _faces = List<List<Rect>>.filled(widget.files.length, const []);

  /// The photos' ids in the upload queue, once they are in it.
  List<String>? _queueIds;

  /// The last section per photo, so switching to "whole" and back keeps it.
  late final _lastPart = List<FrameCrop?>.filled(widget.files.length, null);
  int _page = 0;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _findFacesAround(0);
  }

  @override
  void dispose() {
    _pages.dispose();
    _faceFinder.close();
    super.dispose();
  }

  /// The faces of the shown photo and the next, so it's ready on turning.
  void _findFacesAround(int page) {
    _findFaces(page);
    if (page + 1 < widget.files.length) _findFaces(page + 1);
  }

  /// The photo's faces, once - and the default part around them, shown
  /// unless the user set a part already.
  Future<FoundFaces?> _findFaces(int index) => _found[index] ??= _faceFinder
      .find(widget.files[index].path)
      .then((found) {
        if (found != null && mounted) {
          setState(() {
            _faces[index] = found.faces;
            if (!_isEdited[index]) {
              _crops[index] = _lastPart[index] = found.crop;
            }
          });
        }
        return found;
      });

  /// The queue entries of the photos - null for one that is done.
  List<QueuedPhoto?> _queued(List<QueuedPhoto> queue) => [
    for (final id in _queueIds ?? const <String>[])
      queue.where((photo) => photo.id == id).firstOrNull,
  ];

  /// Before the upload only after asking; while it runs not at all.
  bool get _canLeave =>
      _hasStarted &&
      _queueIds != null &&
      !_queued(ref.read(uploadQueueProvider).value ?? const [])
          .any((photo) => photo?.isUploading ?? false);

  Future<void> _upload() async {
    final account = ref.read(accountProvider).value;
    if (account == null) return;
    final texts = uploadTexts(AppLocalizations.of(context));
    final queue = ref.read(uploadQueueProvider.notifier);
    setState(() => _hasStarted = true);
    var ids = _queueIds;
    if (ids == null) {
      final files = [
        for (final (index, file) in widget.files.indexed)
          (file, _crops[index] ?? await _initialCrop(index)),
      ];
      ids = await queue.add(files, account.album);
      if (mounted) setState(() => _queueIds = ids);
    }
    await queue.upload(texts, ids: ids);
  }

  /// For a photo never looked at: the default section.
  Future<FrameCrop> _initialCrop(int index) async {
    if (await _findFaces(index) case (:final crop, faces: _)?) return crop;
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
      canPop: _canLeave,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _hasStarted) return;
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
            onPageChanged: (page) {
              setState(() => _page = page);
              _findFacesAround(page);
            },
            itemBuilder: (context, index) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FrameCropEditor(
                  image: _previews[index],
                  crop: _crops[index],
                  faces: _faces[index],
                  onChanged: (crop) => setState(() {
                    // The first is the editor's default, not the user's.
                    if (_crops[index] != null) _isEdited[index] = true;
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
              onChanged: (isWhole) => setState(() {
                _isEdited[_page] = true;
                _crops[_page] = isWhole
                    ? const FrameCrop.whole()
                    : _lastPart[_page];
              }),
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

  Widget _progressList(AppLocalizations l10n) {
    final queued = _queued(ref.watch(uploadQueueProvider).value ?? const []);
    if (_queueIds == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final done = queued.where((photo) => photo == null).length;
    final failed = queued.where((photo) => photo?.hasFailed ?? false).length;
    final isRunning = queued.any((photo) => photo?.isUploading ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: widget.files.length,
            itemBuilder: (context, index) => QueuedPhotoTile(
              path: widget.files[index].path,
              name: widget.files[index].name,
              photo: queued[index],
            ),
          ),
        ),
        if (!isRunning)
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
                if (failed > 0) ...[
                  Text(l10n.failedStayInQueue, textAlign: TextAlign.center),
                  OutlinedButton(onPressed: _upload, child: Text(l10n.retry)),
                ],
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
