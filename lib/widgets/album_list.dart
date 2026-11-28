import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/photos.dart';

/// The album the frame shows is usually called this - shown first.
const _frameAlbumName = 'FotoFrame';

/// The user's albums to choose the frame's from; [selectedId] marked.
class AlbumList extends StatelessWidget {
  const AlbumList({
    super.key,
    required this.albums,
    required this.onChoose,
    this.selected,
  });

  final List<PhotoAlbum> albums;
  final ValueChanged<PhotoAlbum> onChoose;

  /// The current album; without one the "FotoFrame" album is marked.
  final PhotoAlbum? selected;

  bool _isSelected(PhotoAlbum album) => switch (selected) {
    final current? =>
      album.id == current.id && album.passphrase == current.passphrase,
    null => album.name == _frameAlbumName,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
            selected: _isSelected(album),
            onTap: () => onChoose(album),
          ),
      ],
    );
  }
}
