import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../core/widgets/demo_badge.dart';
import '../../../data/models/user.dart';

/// Dialog simulasi sidik jari yang selalu berlabel SIMULASI.
///
/// Tidak ada sidik jari asli yang dipindai atau disimpan; hasil hanya
/// pencocokan mock terhadap pasien demo yang dipetakan.
class FingerprintSimulationDialog extends StatefulWidget {
  const FingerprintSimulationDialog({super.key, required this.onSimulate});

  final Future<User?> Function() onSimulate;

  @override
  State<FingerprintSimulationDialog> createState() =>
      _FingerprintSimulationDialogState();
}

class _FingerprintSimulationDialogState
    extends State<FingerprintSimulationDialog> {
  bool _isScanning = false;
  bool _hasResult = false;
  User? _matchedUser;
  Object? _error;

  Future<void> _runSimulation() async {
    setState(() {
      _isScanning = true;
      _error = null;
      _hasResult = false;
      _matchedUser = null;
    });
    try {
      final match = await widget.onSimulate();
      if (!mounted) {
        return;
      }
      setState(() {
        _isScanning = false;
        _hasResult = true;
        _matchedUser = match;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isScanning = false;
        _hasResult = true;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.fingerprint),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.fingerprintDialogTitle)),
          const DemoBadge(),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.fingerprintSimulationNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Icon(
                Icons.fingerprint,
                size: 72,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            if (_isScanning)
              Semantics(
                liveRegion: true,
                label: l10n.runningSimulation,
                excludeSemantics: true,
                child: Center(
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                      const SizedBox(height: 8),
                      Text(l10n.runningSimulation),
                    ],
                  ),
                ),
              )
            else if (_hasResult)
              ..._resultContent(context)
            else
              FilledButton.icon(
                onPressed: _runSimulation,
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.runSimulation),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }

  List<Widget> _resultContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    if (_error != null) {
      return [
        Text(
          l10n.simulationFailed,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.error),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _runSimulation,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.repeatSimulation),
        ),
      ];
    }

    final match = _matchedUser;
    if (match == null) {
      return [
        Text(
          l10n.noDemoPatientMatch,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _runSimulation,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.repeatSimulation),
        ),
      ];
    }

    return [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              l10n.matchedDemoPatient,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              match.fullName,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.simulationStatusDummy,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _runSimulation,
        icon: const Icon(Icons.refresh),
        label: Text(l10n.repeatSimulation),
      ),
    ];
  }
}
