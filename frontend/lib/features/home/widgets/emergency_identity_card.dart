import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../data/models/home_summary.dart';
import '../../../data/models/user.dart';
import '../home_labels.dart';

/// Kartu identitas darurat berisi golongan darah dan status alergi pasien
/// aktif.
///
/// Status alergi `unknown` (NULL/kosong) dibedakan secara visual dan tekstual
/// dari catatan eksplisit "tidak ada alergi" maupun alergi yang tercatat.
class EmergencyIdentityCard extends StatelessWidget {
  const EmergencyIdentityCard({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final bloodType = HomeLabels.bloodType(l10n, user.bloodType?.dbValue);
    final allergyStatus = AllergyStatus.fromRaw(user.allergies);
    final rawAllergies = user.allergies?.trim();
    final allergyValue =
        allergyStatus == AllergyStatus.unknown || rawAllergies == null
        ? HomeLabels.unknown(l10n)
        : rawAllergies;

    return Card(
      key: const ValueKey<String>('home-emergency-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.medical_information_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.emergencyCardTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.bloodtype_outlined,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.bloodTypeLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bloodType,
                        key: const ValueKey<String>('home-blood-type'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _AllergyPanel(status: allergyStatus, value: allergyValue),
          ],
        ),
      ),
    );
  }
}

class _AllergyPanel extends StatelessWidget {
  const _AllergyPanel({required this.status, required this.value});

  final AllergyStatus status;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    final (
      IconData icon,
      String heading,
      String caption,
      Color background,
      Color foreground,
    ) = switch (status) {
      AllergyStatus.unknown => (
        Icons.help_outline,
        l10n.allergyLabel,
        l10n.allergyUnknownCaption,
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurfaceVariant,
      ),
      AllergyStatus.none => (
        Icons.check_circle_outline,
        l10n.allergyLabel,
        l10n.allergyNoneCaption,
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurfaceVariant,
      ),
      AllergyStatus.recorded => (
        Icons.warning_amber_rounded,
        l10n.allergyWarningTitle,
        l10n.allergyRecordedCaption,
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
      ),
    };

    return Container(
      key: const ValueKey<String>('home-allergy-panel'),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: status == AllergyStatus.recorded
            ? Border.all(color: colorScheme.error)
            : null,
      ),
      padding: const EdgeInsets.all(12),
      child: Semantics(
        label: l10n.allergyPanelSemantics(heading, value, caption),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: foreground),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    heading,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    key: const ValueKey<String>('home-allergy-value'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    caption,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
