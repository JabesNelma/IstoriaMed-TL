import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../core/widgets/demo_badge.dart';
import 'widgets/language_selector_card.dart';

/// Halaman Pengaturan aplikasi.
///
/// Menampung preferensi lokal seperti pemilih bahasa. Perubahan locale
/// langsung berlaku dan tersimpan di `app_settings`.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      key: const ValueKey<String>('settings-page'),
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: DemoBadge()),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.settingsSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              const LanguageSelectorCard(),
            ],
          ),
        ),
      ),
    );
  }
}
