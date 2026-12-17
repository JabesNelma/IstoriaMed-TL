import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../data/models/home_summary.dart';
import '../home_labels.dart';

/// Kartu jadwal kontrol berikutnya berdasarkan `next_checkup_date` terdekat
/// yang masih relevan untuk pasien aktif.
class NextCheckupCard extends StatelessWidget {
  const NextCheckupCard({super.key, required this.checkup});

  final UpcomingCheckup? checkup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final checkup = this.checkup;

    return Card(
      key: const ValueKey<String>('home-checkup-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.event_available_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.nextCheckupTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (checkup == null)
              Text(
                l10n.nextCheckupEmpty,
                key: const ValueKey<String>('home-checkup-empty'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              Text(
                HomeLabels.date(l10n, checkup.date),
                key: const ValueKey<String>('home-checkup-date'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.local_hospital_outlined,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      checkup.facilityName,
                      key: const ValueKey<String>('home-checkup-facility'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
