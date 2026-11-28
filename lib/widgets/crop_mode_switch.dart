import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// "Ausschnitt" or "Ganzes Foto".
class CropModeSwitch extends StatelessWidget {
  const CropModeSwitch({
    super.key,
    required this.isWhole,
    required this.onChanged,
  });

  final bool isWhole;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<bool>(
      segments: [
        ButtonSegment(
          value: false,
          icon: const Icon(Icons.crop),
          label: Text(l10n.showPart),
        ),
        ButtonSegment(
          value: true,
          icon: const Icon(Icons.fit_screen),
          label: Text(l10n.showWhole),
        ),
      ],
      selected: {isWhole},
      onSelectionChanged: (selected) => onChanged(selected.first),
    );
  }
}
