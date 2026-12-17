import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../core/widgets/demo_badge.dart';
import '../../../data/models/user.dart';
import '../pre_examination_labels.dart';

/// Dialog simulasi identifikasi sidik jari untuk flow pemeriksaan pasien.
///
/// Selalu berlabel SIMULASI. Hasil hanya memilih pasien demo yang telah
/// dipetakan; tidak ada citra sidik jari atau template biometrik yang
/// disimpan. Dialog mengembalikan [User] terpilih saat pengguna menekan
/// tombol buka pemeriksaan.
class BiometricIdentificationDialog extends StatefulWidget {
  const BiometricIdentificationDialog({super.key, required this.onIdentify});

  final Future<User?> Function() onIdentify;

  @override
  State<BiometricIdentificationDialog> createState() =>
      _BiometricIdentificationDialogState();
}

class _BiometricIdentificationDialogState
    extends State<BiometricIdentificationDialog> {
  bool _isScanning = false;
  bool _hasResult = false;
  User? _matchedPatient;
  Object? _error;

  Future<void> _runSimulation() async {
    setState(() {
      _isScanning = true;
      _hasResult = false;
      _matchedPatient = null;
      _error = null;
    });
    try {
      final match = await widget.onIdentify();
      if (!mounted) {
        return;
      }
      setState(() {
        _isScanning = false;
        _hasResult = true;
        _matchedPatient = match;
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
      key: const ValueKey<String>('biometric-identification-dialog'),
      title: Row(
        children: [
          const Icon(Icons.fingerprint),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.biometricDialogTitle)),
          const DemoBadge(),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: const ValueKey<String>('biometric-simulation-label'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                PreExaminationLabels.simulatedBiometricNote(l10n),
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
              ..._buildResult(context)
            else
              FilledButton.icon(
                key: const ValueKey<String>('biometric-simulation-start'),
                onPressed: _runSimulation,
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.biometricRunButton),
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

  List<Widget> _buildResult(BuildContext context) {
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
          key: const ValueKey<String>('biometric-simulation-retry'),
          onPressed: _runSimulation,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.repeatSimulation),
        ),
      ];
    }

    final patient = _matchedPatient;
    if (patient == null) {
      return [
        Text(
          l10n.biometricNoMapped,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const ValueKey<String>('biometric-simulation-retry'),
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
              l10n.biometricSelectedTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              patient.fullName,
              key: const ValueKey<String>('biometric-matched-patient-name'),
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
      FilledButton.icon(
        key: const ValueKey<String>('biometric-open-examination'),
        onPressed: () => Navigator.of(context).pop(patient),
        icon: const Icon(Icons.medical_services_outlined),
        label: Text(l10n.openExamination),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const ValueKey<String>('biometric-simulation-retry'),
        onPressed: _runSimulation,
        icon: const Icon(Icons.refresh),
        label: Text(l10n.repeatSimulation),
      ),
    ];
  }
}
