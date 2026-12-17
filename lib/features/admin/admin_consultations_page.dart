import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../core/utils/locale_date_formatter.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/consultation_entry.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/medical_record_repository.dart';
import '../profile/profile_labels.dart';

/// Halaman read-only daftar konsultasi yang dibuat pada tanggal lokal hari ini.
///
/// Admin hanya dapat melihat; tidak ada tombol edit atau hapus.
class AdminConsultationsPage extends StatefulWidget {
  const AdminConsultationsPage({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  State<AdminConsultationsPage> createState() => _AdminConsultationsPageState();
}

class _AdminConsultationsPageState extends State<AdminConsultationsPage> {
  bool _started = false;
  bool _loading = false;
  Object? _error;
  List<ConsultationEntry>? _entries;

  DateTime get _today {
    final now = (widget.clock ?? DateTime.now)();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller != null) {
      _load(controller);
    }
  }

  Future<void> _load(ActiveAccountController controller) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await MedicalRecordRepository(
        controller.database,
      ).listConsultationsOnLocalDay(_today);
      if (!mounted) {
        return;
      }
      setState(() {
        _entries = entries;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    final todayText = ProfileLabels.date(l10n, _today);

    final Widget content;
    if (controller == null) {
      content = EmptyStateView(
        icon: Icons.medical_information_outlined,
        title: l10n.adminConsultationsTitle,
        message: l10n.adminConsultationsEmptyMessage,
      );
    } else if (_loading) {
      content = LoadingStateView(message: l10n.adminConsultationsLoading);
    } else if (_error != null) {
      content = ErrorStateView(
        message: l10n.adminConsultationsError,
        onRetry: () => _load(controller),
      );
    } else if ((_entries ?? const <ConsultationEntry>[]).isEmpty) {
      content = EmptyStateView(
        icon: Icons.medical_information_outlined,
        title: l10n.adminConsultationsEmptyTitle,
        message: l10n.adminConsultationsEmptyMessage,
      );
    } else {
      final entries = _entries!;
      content = ListView.separated(
        key: const ValueKey<String>('admin-consultations-list'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        itemCount: entries.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text(
                l10n.adminConsultationsCount(entries.length),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }
          return _ConsultationCard(entry: entries[index - 1]);
        },
      );
    }

    return Column(
      key: const ValueKey<String>('admin-consultations-page'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.adminConsultationsTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.adminConsultationsDateLabel(todayText),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.adminConsultationsSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey<String>('admin-consultations-refresh'),
                tooltip: l10n.retry,
                onPressed: controller == null ? null : () => _load(controller),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  const _ConsultationCard({required this.entry});

  final ConsultationEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final record = entry.record;
    final localTime = record.createdAt.toLocal();
    final timeText =
        '${ProfileLabels.date(l10n, localTime)} ${LocaleDateFormatter.time(localTime)}';
    final diagnosis = record.assessmentDiagnosis?.trim();

    Widget field(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.bodyMedium),
          ],
        ),
      );
    }

    return Card(
      key: ValueKey<String>('admin-consultation-item-${record.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.patientName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            field(l10n.adminConsultationPatientLabel, entry.patientName),
            field(
              l10n.adminConsultationExaminerLabel,
              '${record.examinerName} (${ProfileLabels.role(l10n, record.examinerRole)})',
            ),
            field(l10n.adminConsultationTimeLabel, timeText),
            field(l10n.adminConsultationComplaintLabel, record.subjective),
            field(
              l10n.adminConsultationDiagnosisLabel,
              diagnosis == null || diagnosis.isEmpty
                  ? l10n.notRecorded
                  : diagnosis,
            ),
            field(l10n.adminConsultationFacilityLabel, record.facilityName),
          ],
        ),
      ),
    );
  }
}
