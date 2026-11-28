import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../services/biometric_lock.dart';

/// Shown at launch while the biometric lock is on; asks right away.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _isAsking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (_isAsking) return;
    setState(() => _isAsking = true);
    final isUnlocked = await ref
        .read(biometricLockProvider)
        .authenticate(reason: AppLocalizations.of(context).unlockReason);
    if (!mounted) return;
    setState(() => _isAsking = false);
    if (isUnlocked) ref.read(isLockedProvider.notifier).unlock();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            const Icon(Icons.lock, size: 56),
            Text(l10n.appLocked, style: Theme.of(context).textTheme.titleLarge),
            FilledButton.icon(
              onPressed: _isAsking ? null : _unlock,
              icon: const Icon(Icons.fingerprint),
              label: Text(l10n.unlock),
            ),
          ],
        ),
      ),
    );
  }
}
