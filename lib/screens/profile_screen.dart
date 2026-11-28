import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../services/biometric_lock.dart';
import '../state/account.dart';
import '../state/upload_queue.dart';
import '../widgets/diagnostic_log_settings.dart';
import '../widgets/profile_avatar.dart';
import 'album_picker_screen.dart';
import 'queue_screen.dart';

/// Who is signed in where, the album, the upload queue, the lock, the log
/// and signing out.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isLockSupported = false;
  bool _isLockEnabled = false;

  @override
  void initState() {
    super.initState();
    final lock = ref.read(biometricLockProvider);
    Future.wait([lock.isDeviceSupported(), lock.isEnabled()]).then((values) {
      if (!mounted) return;
      setState(() {
        _isLockSupported = values[0];
        _isLockEnabled = values[1];
      });
    });
  }

  Future<void> _setLock(bool isEnabled) async {
    final lock = ref.read(biometricLockProvider);
    // Only who can unlock may turn it on - else it would lock them out.
    if (isEnabled &&
        !await lock.authenticate(
          reason: AppLocalizations.of(context).unlockReason,
        )) {
      return;
    }
    await lock.setEnabled(isEnabled);
    if (mounted) setState(() => _isLockEnabled = isEnabled);
  }

  Future<void> _logout() async {
    await ref.read(accountProvider.notifier).logout();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = ref.watch(accountProvider).value;
    final queueCount = ref.watch(uploadQueueProvider).value?.length ?? 0;
    if (account == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profile)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            Center(child: ProfileAvatar(user: account.user, radius: 40)),
            const SizedBox(height: 12),
            Text(
              account.user,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              account.serverUrl,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.photo_album),
              title: Text(l10n.frameAlbum),
              subtitle: Text(account.album.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AlbumPickerScreen(),
                ),
              ),
            ),
            ListTile(
              leading: Badge.count(
                count: queueCount,
                isLabelVisible: queueCount > 0,
                child: const Icon(Icons.cloud_upload_outlined),
              ),
              title: Text(l10n.queueTitle),
              subtitle: Text(
                queueCount == 0
                    ? l10n.queueEmpty
                    : l10n.queueWaiting(queueCount),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const QueueScreen()),
              ),
            ),
            if (_isLockSupported)
              SwitchListTile(
                secondary: const Icon(Icons.fingerprint),
                title: Text(l10n.biometricLock),
                subtitle: Text(l10n.biometricLockHint),
                value: _isLockEnabled,
                onChanged: _setLock,
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DiagnosticLogSettings(serverUrl: account.serverUrl),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: Text(l10n.logout),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
