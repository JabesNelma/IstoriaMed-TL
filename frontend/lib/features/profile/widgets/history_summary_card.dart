import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../data/models/medical_record.dart';
import '../profile_labels.dart';

/// Ringkasan singkat riwayat medis pasien aktif dengan akses cepat ke Istoria.
class HistorySummaryCard extends StatelessWidget {
  const HistorySummaryCard({
    super.key,
    required this.isLoading,
    required this.records,
    required this.error,
    this.onRetry,
    this.onOpenHistory,
  });

  final bool isLoading;
  final List<MedicalRecord>? records;
  final Object? error;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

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
                  Icons.history_edu_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.profileHistoryTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading)
              Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.profileHistoryLoading,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              )
            else if (error != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.profileHistoryError,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.retry),
                    ),
                  ],
                ],
              )
            else
              ..._content(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final records = this.records;

    if (records == null || records.isEmpty) {
      return [
        Text(
          l10n.profileHistoryEmpty,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ];
    }

    final latest = records.first;
    final diagnosis = ProfileLabels.orNotRecorded(
      l10n,
      latest.assessmentDiagnosis,
    );

    return [
      Text(
        l10n.profileHistoryCount(records.length),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        l10n.profileHistoryLast(ProfileLabels.dateTime(l10n, latest.createdAt)),
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        '${latest.facilityName} • $diagnosis',
        style: theme.textTheme.bodySmall,
      ),
      if (onOpenHistory != null) ...[
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onOpenHistory,
            icon: const Icon(Icons.open_in_new),
            label: Text(l10n.profileViewIstoria),
          ),
        ),
      ],
    ];
  }
}
