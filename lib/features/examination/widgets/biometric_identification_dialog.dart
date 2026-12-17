import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';
import '../../../core/biometric/biometric_labels.dart';
import '../../../core/biometric/biometric_service.dart';
import '../../../core/widgets/demo_badge.dart';
import '../../../data/models/user.dart';
import '../pre_examination_labels.dart';

/// Dialog identifikasi sidik jari untuk flow pemeriksaan pasien.
///
/// Tombol utama memicu prompt sidik jari asli perangkat melalui
/// [BiometricService]. Jika sukses, pasien demo yang dipetakan melalui token
/// dummy dipilih. Bila perangkat tidak mendukung atau verifikasi gagal,
/// tampil pesan error dan fallback simulasi berlabel SIMULASI. Tidak ada citra
/// atau template biometrik yang disimpan.
class BiometricIdentificationDialog extends StatefulWidget {
  const BiometricIdentificationDialog({
    super.key,
    required this.onIdentify,
    required this.biometricService,
  });

  final Future<User?> Function() onIdentify;
  final BiometricService biometricService;

  @override
  State<BiometricIdentificationDialog> createState() =>
      _BiometricIdentificationDialogState();
}

class _BiometricIdentificationDialogState
    extends State<BiometricIdentificationDialog> {
  bool _isBusy = false;
  bool _isAuthenticating = false;
  bool _hasResult = false;
  User? _matchedPatient;
  BiometricAuthStatus? _authStatus;

  Future<void> _runAuthenticate() async {
    if (_isBusy) {
      return;
    }
    final l10n = context.l10n;
    setState(() {
      _isBusy = true;
      _isAuthenticating = true;
      _hasResult = false;
      _matchedPatient = null;
      _authStatus = null;
    });
    final result = await widget.biometricService.authenticate(
      reason: l10n.biometricPromptReason,
    );
    if (!mounted) {
      return;
    }
    if (!result.isAuthenticated) {
      setState(() {
        _isBusy = false;
        _isAuthenticating = false;
        _authStatus = result.status;
      });
      return;
    }
    await _resolvePatient();
  }

  Future<void> _runSimulation() async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _isAuthenticating = false;
      _hasResult = false;
      _matchedPatient = null;
      _authStatus = null;
    });
    await _resolvePatient();
  }

  Future<void> _resolvePatient() async {
    try {
      final match = await widget.onIdentify();
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _isAuthenticating = false;
        _hasResult = true;
        _matchedPatient = match;
        _authStatus = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _isAuthenticating = false;
        _hasResult = false;
        _authStatus = BiometricAuthStatus.error;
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
            if (_isBusy)
              Semantics(
                liveRegion: true,
                label: _isAuthenticating
                    ? l10n.biometricVerifying
                    : l10n.runningSimulation,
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
                      Text(
                        _isAuthenticating
                            ? l10n.biometricVerifying
                            : l10n.runningSimulation,
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              if (_authStatus != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    BiometricLabels.message(l10n, _authStatus!),
                    key: const ValueKey<String>('biometric-auth-error'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ),
              if (_hasResult) ..._buildResult(context),
              FilledButton.icon(
                key: const ValueKey<String>('biometric-authenticate'),
                onPressed: _runAuthenticate,
                icon: const Icon(Icons.fingerprint),
                label: Text(l10n.biometricVerifyButton),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey<String>('biometric-simulation-start'),
                onPressed: _runSimulation,
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.biometricRunButton),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.biometricFallbackHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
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

    final patient = _matchedPatient;
    if (patient == null) {
      return [
        Text(
          l10n.biometricNoMapped,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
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
      const SizedBox(height: 12),
    ];
  }
}
