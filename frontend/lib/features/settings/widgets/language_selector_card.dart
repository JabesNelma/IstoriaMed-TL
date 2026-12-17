import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';
import '../../../app/providers/locale_scope.dart';
import '../../../data/providers/locale_controller.dart';

/// Pemilih bahasa aplikasi: Tetum, Português, dan Bahasa Indonesia.
///
/// Perubahan locale langsung berlaku tanpa restart dan disimpan ke
/// `app_settings`.
class LanguageSelectorCard extends StatelessWidget {
  const LanguageSelectorCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LocaleScope.maybeOf(context);
    if (controller == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    String languageName(Locale locale) {
      return switch (locale.languageCode) {
        'tet' => l10n.languageTet,
        'pt' => l10n.languagePt,
        'id' => l10n.languageId,
        _ => locale.languageCode,
      };
    }

    return Card(
      key: const ValueKey<String>('settings-language-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.translate, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.languageTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final locale in LocaleController.supportedLocales)
                  ChoiceChip(
                    key: ValueKey<String>(
                      'language-option-${locale.languageCode}',
                    ),
                    label: Text(languageName(locale)),
                    selected:
                        controller.locale.languageCode == locale.languageCode,
                    onSelected: (_) => controller.setLocale(locale),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
