import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../core/widgets/sync_status_icon.dart';
import '../../../data/models/istoria_entry.dart';
import '../istoria_labels.dart';

/// Kartu satu pemeriksaan pada timeline Istoria.
///
/// Hanya menampilkan ringkasan read-only; ketuk untuk membuka detail.
class IstoriaTimelineItem extends StatelessWidget {
  const IstoriaTimelineItem({super.key, required this.entry, this.onTap});

  final IstoriaEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final record = entry.record;
    final examinerRole = IstoriaLabels.role(l10n, record.examinerRole);

    return Semantics(
      button: true,
      hint: l10n.openExamDetailSemantics,
      child: Card(
        key: ValueKey<String>('istoria-item-${record.id}'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.medical_information_outlined,
                    size: 22,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        IstoriaLabels.dateTime(l10n, record.createdAt),
                        key: ValueKey<String>('istoria-item-date-${record.id}'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.facilityName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        IstoriaLabels.orNotRecorded(l10n, record.subjective),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.istoriaDiagnosisLine(
                          IstoriaLabels.orNotRecorded(
                            l10n,
                            record.assessmentDiagnosis,
                          ),
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.istoriaMedicationLine(
                          IstoriaLabels.medicationNames(
                            l10n,
                            entry.prescriptions,
                          ),
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.istoriaExaminerLine(
                          record.examinerName,
                          examinerRole,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Column(
                  children: [
                    SyncStatusIcon(
                      key: ValueKey<String>('sync-status-record-${record.id}'),
                      id: 'record-${record.id}',
                      status: record.syncStatus,
                    ),
                    const SizedBox(height: 8),
                    Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                      semanticLabel: l10n.openExamDetailSemantics,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
