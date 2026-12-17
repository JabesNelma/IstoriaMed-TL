import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../app/providers/active_account_scope.dart';
import '../../../data/database/app_database.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/istoria_entry.dart';
import '../../../data/models/medical_record.dart';
import '../../../data/models/user.dart';
import '../../../data/repositories/istoria_repository.dart';
import '../../istoria/istoria_labels.dart';
import '../pre_examination_labels.dart';

/// Ringkasan pra-pemeriksaan untuk pasien terpilih: peringatan alergi,
/// pemeriksa terdahulu, dan riwayat pemeriksaan terbaru milik pasien tersebut.
///
/// Seluruh data diambil dari `IstoriaRepository` dengan `patient_id` pasien
/// terpilih sehingga riwayat pasien lain tidak pernah ikut tampil.
class PreExaminationSummary extends StatefulWidget {
  const PreExaminationSummary({super.key, required this.patient});

  final User patient;

  @override
  State<PreExaminationSummary> createState() => _PreExaminationSummaryState();
}

class _PreExaminationSummaryState extends State<PreExaminationSummary> {
  static const int maxHistoryItems = 5;

  String? _loadedPatientId;
  bool _loading = false;
  Object? _error;
  List<IstoriaEntry>? _entries;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureLoaded();
  }

  @override
  void didUpdateWidget(covariant PreExaminationSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.patient.id != widget.patient.id) {
      _ensureLoaded();
    }
  }

  void _ensureLoaded() {
    final patientId = widget.patient.id;
    if (_loadedPatientId == patientId) {
      return;
    }
    _loadedPatientId = patientId;
    _entries = null;
    _error = null;
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      _loading = false;
      _error = StateError('Database lokal belum tersedia');
      return;
    }
    _loading = true;
    _load(controller.database, patientId);
  }

  Future<void> _load(AppDatabase database, String patientId) async {
    try {
      final entries = await IstoriaRepository(
        database,
      ).loadTimelineForPatient(patientId);
      if (!mounted || _loadedPatientId != patientId) {
        return;
      }
      setState(() {
        _entries = entries;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || _loadedPatientId != patientId) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _retry() {
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return;
    }
    final patientId = widget.patient.id;
    setState(() {
      _loading = true;
      _error = null;
      _entries = null;
    });
    _load(controller.database, patientId);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      key: const ValueKey<String>('pre-exam-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          PreExaminationLabels.sectionTitle(l10n),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        _AllergyCard(patient: widget.patient),
        const SizedBox(height: 12),
        _buildContent(context),
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: l10n.loadingPreExamSummary,
            excludeSemantics: true,
            child: const CircularProgressIndicator(
              key: ValueKey<String>('pre-exam-summary-loading'),
            ),
          ),
        ),
      );
    }
    if (_error != null) {
      return Semantics(
        liveRegion: true,
        child: Card(
          key: const ValueKey<String>('pre-exam-summary-error'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.preExamSummaryLoadError,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('pre-exam-summary-retry'),
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retry),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final entries = _entries ?? const <IstoriaEntry>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PriorExaminersCard(entries: entries),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Card(
            key: const ValueKey<String>('pre-exam-history-empty'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                PreExaminationLabels.historyEmpty(l10n),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          _HistoryCard(
            entries: entries.take(maxHistoryItems).toList(growable: false),
          ),
      ],
    );
  }
}

class _AllergyCard extends StatelessWidget {
  const _AllergyCard({required this.patient});

  final User patient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final summary = PreExaminationLabels.classifyAllergy(patient.allergies);

    final Color background;
    final Color foreground;
    final IconData icon;
    final String title;
    final String? detail;

    switch (summary.status) {
      case AllergyStatus.recorded:
        background = colorScheme.errorContainer;
        foreground = colorScheme.onErrorContainer;
        icon = Icons.warning_amber_rounded;
        title = PreExaminationLabels.allergyWarningTitle(l10n);
        detail = summary.text;
      case AllergyStatus.noneKnown:
        background = colorScheme.secondaryContainer;
        foreground = colorScheme.onSecondaryContainer;
        icon = Icons.check_circle_outline;
        title = PreExaminationLabels.allergyNoneTitle(l10n);
        final raw = summary.text;
        detail = raw != null && raw.toLowerCase() != title.toLowerCase()
            ? raw
            : null;
      case AllergyStatus.unknown:
        background = colorScheme.surfaceContainerHighest;
        foreground = colorScheme.onSurfaceVariant;
        icon = Icons.help_outline;
        title = PreExaminationLabels.allergyUnknownTitle(l10n);
        detail = PreExaminationLabels.allergyUnknownMessage(l10n);
    }

    final key = switch (summary.status) {
      AllergyStatus.recorded => const ValueKey<String>('pre-exam-allergy-card'),
      AllergyStatus.noneKnown => const ValueKey<String>(
        'pre-exam-allergy-none',
      ),
      AllergyStatus.unknown => const ValueKey<String>(
        'pre-exam-allergy-unknown',
      ),
    };

    return Semantics(
      container: true,
      liveRegion: summary.isWarning,
      label: summary.isWarning
          ? l10n.preExamAllergySemantics(summary.text ?? '')
          : title,
      child: Card(
        key: key,
        margin: EdgeInsets.zero,
        color: background,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        key: const ValueKey<String>('pre-exam-allergy-text'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                          fontWeight: summary.isWarning
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorExaminersCard extends StatelessWidget {
  const _PriorExaminersCard({required this.entries});

  final List<IstoriaEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final examiners = _collectExaminers(entries);

    return Card(
      key: const ValueKey<String>('pre-exam-prior-examiners'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.medical_services_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    PreExaminationLabels.priorExaminersTitle(l10n),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (examiners.isEmpty)
              Text(
                PreExaminationLabels.priorExaminersEmpty(l10n),
                key: const ValueKey<String>('pre-exam-examiners-empty'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              for (final examiner in examiners) ...[
                _ExaminerRow(examiner: examiner),
                if (examiner != examiners.last) const Divider(height: 20),
              ],
          ],
        ),
      ),
    );
  }

  static List<_PriorExaminer> _collectExaminers(List<IstoriaEntry> entries) {
    final seen = <String>{};
    final examiners = <_PriorExaminer>[];
    for (final entry in entries) {
      final record = entry.record;
      if (!seen.add(record.examinerId)) {
        continue;
      }
      examiners.add(
        _PriorExaminer(
          examinerId: record.examinerId,
          name: record.examinerName,
          role: record.examinerRole,
          facility: record.facilityName,
          lastDate: record.createdAt,
        ),
      );
    }
    return examiners;
  }
}

class _PriorExaminer {
  const _PriorExaminer({
    required this.examinerId,
    required this.name,
    required this.role,
    required this.facility,
    required this.lastDate,
  });

  final String examinerId;
  final String name;
  final UserRole role;
  final String facility;
  final DateTime lastDate;
}

class _ExaminerRow extends StatelessWidget {
  const _ExaminerRow({required this.examiner});

  final _PriorExaminer examiner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Row(
      key: ValueKey<String>('pre-exam-examiner-${examiner.examinerId}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.badge_outlined,
          size: 18,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                examiner.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${IstoriaLabels.role(l10n, examiner.role)} • ${examiner.facility}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                l10n.preExamLastExaminer(
                  IstoriaLabels.dateTime(l10n, examiner.lastDate),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entries});

  final List<IstoriaEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Card(
      key: const ValueKey<String>('pre-exam-history-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    PreExaminationLabels.historyTitle(l10n),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final entry in entries) ...[
              _HistoryItem(record: entry.record),
              if (entry != entries.last) const Divider(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  const _HistoryItem({required this.record});

  final MedicalRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Column(
      key: ValueKey<String>('pre-exam-history-${record.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${IstoriaLabels.dateTime(l10n, record.createdAt)} • ${record.facilityName}',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.preExamHistoryExaminer(
            record.examinerName,
            IstoriaLabels.role(l10n, record.examinerRole),
          ),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.preExamHistoryComplaint(
            IstoriaLabels.orNotRecorded(l10n, record.subjective),
          ),
          style: theme.textTheme.bodySmall,
        ),
        Text(
          l10n.istoriaDiagnosisLine(
            IstoriaLabels.orNotRecorded(l10n, record.assessmentDiagnosis),
          ),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
