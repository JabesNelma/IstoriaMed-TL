import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../data/models/user.dart';
import '../profile_labels.dart';

/// Kartu biodata read-only pasien/tenaga medis aktif.
class BiodataCard extends StatelessWidget {
  const BiodataCard({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final entries = <(String, String)>[
      (l10n.biodataFullName, ProfileLabels.orNotRecorded(l10n, user.fullName)),
      (
        l10n.biodataBirthDate,
        ProfileLabels.birthDate(l10n, user.birthDate, user.birthYear),
      ),
      (l10n.biodataGender, ProfileLabels.gender(l10n, user.gender)),
      (
        l10n.biodataMunicipality,
        ProfileLabels.orNotRecorded(l10n, user.municipality),
      ),
      (l10n.biodataPostu, ProfileLabels.orNotRecorded(l10n, user.postu)),
      (l10n.biodataSuco, ProfileLabels.orNotRecorded(l10n, user.suco)),
      (l10n.biodataAldeia, ProfileLabels.orNotRecorded(l10n, user.aldeia)),
      (l10n.biodataPhone, ProfileLabels.orNotRecorded(l10n, user.phone)),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.badge_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.biodataTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < entries.length; index++) ...[
              if (index > 0) const Divider(height: 16),
              _BiodataRow(label: entries[index].$1, value: entries[index].$2),
            ],
          ],
        ),
      ),
    );
  }
}

class _BiodataRow extends StatelessWidget {
  const _BiodataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
