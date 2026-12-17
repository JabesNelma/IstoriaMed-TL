import 'package:flutter/material.dart';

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

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.fingerprint),
          SizedBox(width: 8),
          Expanded(child: Text('Sidik Jari')),
          DemoBadge(),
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
                'SIMULASI — tidak ada sidik jari asli yang dipindai atau '
                'disimpan. Hasil hanya pencocokan terhadap pasien demo.',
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
              const Center(
                child: Column(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    SizedBox(height: 8),
                    Text('Menjalankan simulasi...'),
                  ],
                ),
              )
            else if (_hasResult)
              ..._resultContent(context)
            else
              FilledButton.icon(
                onPressed: _runSimulation,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Jalankan Simulasi'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }

  List<Widget> _resultContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_error != null) {
      return [
        Text(
          'Simulasi gagal dijalankan. Silakan coba lagi.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.error),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _runSimulation,
          icon: const Icon(Icons.refresh),
          label: const Text('Ulangi Simulasi'),
        ),
      ];
    }

    final match = _matchedUser;
    if (match == null) {
      return [
        Text(
          'Tidak ada pasien demo yang cocok dengan simulasi ini.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _runSimulation,
          icon: const Icon(Icons.refresh),
          label: const Text('Ulangi Simulasi'),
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
              'Cocok dengan pasien demo:',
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
              'Status: SIMULASI (dummy, bukan identitas resmi)',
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
        label: const Text('Ulangi Simulasi'),
      ),
    ];
  }
}
