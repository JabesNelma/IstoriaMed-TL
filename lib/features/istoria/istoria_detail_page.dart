import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';

import '../../core/widgets/demo_badge.dart';
import '../../data/models/istoria_entry.dart';
import '../../data/models/prescription.dart';
import 'istoria_labels.dart';

/// Detail pemeriksaan read-only: metadata pemeriksa, fasilitas, SOAP, tanda
/// vital, dan obat/resep.
///
/// Halaman ini sengaja tidak memiliki tombol ubah atau hapus.
class IstoriaDetailPage extends StatelessWidget {
  const IstoriaDetailPage({super.key, required this.entry});

  final IstoriaEntry entry;

  @override
  Widget build(BuildContext context) {
    final record = entry.record;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.istoriaDetailTitle,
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
        child: Semantics(
          label: l10n.istoriaDetailTitle,
          child: SingleChildScrollView(
            key: const ValueKey<String>('istoria-detail-scroll'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.istoriaRecordCardTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.istoriaRecordDemoNote,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MetadataRow(
                          icon: Icons.event_outlined,
                          label: l10n.fieldDate,
                          value: IstoriaLabels.dateTime(l10n, record.createdAt),
                          valueKey: const ValueKey<String>(
                            'istoria-detail-date',
                          ),
                        ),
                        _MetadataRow(
                          icon: Icons.local_hospital_outlined,
                          label: l10n.fieldFacility,
                          value: record.facilityName,
                          valueKey: const ValueKey<String>(
                            'istoria-detail-facility',
                          ),
                        ),
                        _MetadataRow(
                          icon: Icons.badge_outlined,
                          label: l10n.fieldExaminer,
                          value:
                              '${record.examinerName} '
                              '(${IstoriaLabels.role(l10n, record.examinerRole)})',
                          valueKey: const ValueKey<String>(
                            'istoria-detail-examiner',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _SoapSection(
                  title: l10n.soapSectionSubjective,
                  icon: Icons.record_voice_over_outlined,
                  children: [
                    _FieldBlock(
                      label: l10n.fieldChiefComplaint,
                      value: IstoriaLabels.orNotRecorded(
                        l10n,
                        record.subjective,
                      ),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-subjective',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SoapSection(
                  title: l10n.soapSectionObjective,
                  icon: Icons.monitor_heart_outlined,
                  children: [
                    _FieldBlock(
                      label: l10n.fieldSystolic,
                      value: IstoriaLabels.systolic(
                        l10n,
                        record.bloodPressureSystolic,
                      ),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-vital-systolic',
                      ),
                    ),
                    _FieldBlock(
                      label: l10n.fieldDiastolic,
                      value: IstoriaLabels.diastolic(
                        l10n,
                        record.bloodPressureDiastolic,
                      ),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-vital-diastolic',
                      ),
                    ),
                    _FieldBlock(
                      label: l10n.fieldTemperature,
                      value: IstoriaLabels.temperature(
                        l10n,
                        record.temperature,
                      ),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-vital-temperature',
                      ),
                    ),
                    _FieldBlock(
                      label: l10n.fieldWeight,
                      value: IstoriaLabels.weight(l10n, record.weight),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-vital-weight',
                      ),
                    ),
                    _FieldBlock(
                      label: l10n.fieldPulse,
                      value: IstoriaLabels.pulse(l10n, record.pulse),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-vital-pulse',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SoapSection(
                  title: l10n.soapSectionAssessment,
                  icon: Icons.fact_check_outlined,
                  children: [
                    _FieldBlock(
                      label: l10n.fieldDiagnosis,
                      value: IstoriaLabels.orNotRecorded(
                        l10n,
                        record.assessmentDiagnosis,
                      ),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-diagnosis',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SoapSection(
                  title: l10n.soapSectionPlan,
                  icon: Icons.assignment_outlined,
                  children: [
                    _FieldBlock(
                      label: l10n.fieldTreatmentPlan,
                      value: IstoriaLabels.orNotRecorded(
                        l10n,
                        record.treatmentPlan,
                      ),
                      valueKey: const ValueKey<String>('istoria-detail-plan'),
                    ),
                    _FieldBlock(
                      label: l10n.fieldNextCheckup,
                      value: IstoriaLabels.date(l10n, record.nextCheckupDate),
                      valueKey: const ValueKey<String>(
                        'istoria-detail-next-checkup',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.medicationsTitle,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (entry.prescriptions.isEmpty)
                      Text(
                        l10n.notRecorded,
                        key: const ValueKey<String>(
                          'istoria-detail-prescriptions-empty',
                        ),
                        style: theme.textTheme.bodyMedium,
                      )
                    else
                      Column(
                        key: const ValueKey<String>(
                          'istoria-detail-prescriptions',
                        ),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final prescription in entry.prescriptions)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _PrescriptionTile(
                                prescription: prescription,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.istoriaReadOnlyNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoapSection extends StatelessWidget {
  const _SoapSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  key: valueKey,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldBlock extends StatelessWidget {
  const _FieldBlock({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(value, key: valueKey, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _PrescriptionTile extends StatelessWidget {
  const _PrescriptionTile({required this.prescription});

  final Prescription prescription;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Container(
      key: ValueKey<String>('istoria-detail-rx-${prescription.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            prescription.medicineName,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.prescriptionDosage(prescription.dosage),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            l10n.prescriptionFrequency(
              IstoriaLabels.frequency(l10n, prescription.frequencyPerDay),
            ),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            l10n.prescriptionDuration(
              IstoriaLabels.duration(l10n, prescription.durationDays),
            ),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            l10n.prescriptionReminderTimes(
              IstoriaLabels.reminderTimes(l10n, prescription),
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
