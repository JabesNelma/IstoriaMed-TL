import 'package:flutter/material.dart';

import '../../../app/localization/l10n.dart';

import '../../../core/policy/role_policy.dart';
import '../../../core/utils/date_codec.dart';
import '../../../data/models/enums.dart';
import '../soap_assessment_plan_validator.dart';
import '../soap_form_labels.dart';
import '../soap_validator.dart';

/// Form SOAP tahap 2: Subjective, Objective, Assessment, dan Plan.
///
/// Validasi S/O dilakukan di [SoapValidator], sedangkan Assessment/Plan
/// dilakukan di [SoapAssessmentPlanValidator] berdasarkan role akun aktif.
/// Dokter dapat mengisi diagnosis, resep, dan tanggal kontrol; perawat/bidan
/// hanya melihat bagian S/O karena A/P disembunyikan sesuai kebijakan role.
/// Nilai ekstrem memunculkan dialog konfirmasi dan tidak dikoreksi otomatis.
/// Semua input dipertahankan saat validasi gagal.
class SoapSubjectiveObjectiveForm extends StatefulWidget {
  const SoapSubjectiveObjectiveForm({
    super.key,
    this.role = UserRole.doctor,
    this.examinationDate,
    this.onValidated,
    this.onSave,
    this.onDirtyChanged,
  });

  /// Role akun tenaga medis yang sedang mengisi form.
  final UserRole role;

  /// Tanggal pemeriksaan untuk memvalidasi tanggal kontrol.
  ///
  /// Default ke tanggal hari ini bila `null`.
  final DateTime? examinationDate;

  /// Dipanggil setelah seluruh input SOAP valid (dan nilai ekstrem
  /// dikonfirmasi).
  final ValueChanged<SoapFormData>? onValidated;

  /// Menyimpan data SOAP tervalidasi ke repository.
  ///
  /// Bila `null`, tombol simpan tidak ditampilkan (misalnya pada mode
  /// validasi saja).
  final Future<void> Function(SoapFormData data)? onSave;

  /// Dipanggil saat status form berubah antara bersih dan memiliki perubahan
  /// belum disimpan. Dipakai halaman induk untuk konfirmasi sebelum keluar.
  final ValueChanged<bool>? onDirtyChanged;

  @override
  State<SoapSubjectiveObjectiveForm> createState() =>
      _SoapSubjectiveObjectiveFormState();
}

class _SoapSubjectiveObjectiveFormState
    extends State<SoapSubjectiveObjectiveForm> {
  final TextEditingController _subjectiveController = TextEditingController();
  final TextEditingController _subjectiveDetailController =
      TextEditingController();
  final TextEditingController _systolicController = TextEditingController();
  final TextEditingController _diastolicController = TextEditingController();
  final TextEditingController _temperatureController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _pulseController = TextEditingController();
  final TextEditingController _freeDiagnosisController =
      TextEditingController();
  final TextEditingController _planNoteController = TextEditingController();
  final TextEditingController _nextCheckupController = TextEditingController();

  final List<_PrescriptionEntry> _prescriptions = <_PrescriptionEntry>[
    _PrescriptionEntry(),
  ];

  String? _selectedQuickDiagnosis;
  SoapValidationResult? _validation;
  SoapAssessmentPlanValidationResult? _assessmentValidation;
  SoapFormData? _validatedData;
  SoapFormData? _savedData;
  String? _saveError;
  bool _submitting = false;
  bool _saving = false;
  bool _dirty = false;

  bool get _canEditAssessment =>
      RolePolicy.can(widget.role, AppCapability.editSoapAssessment);

  bool get _canEditPlan =>
      RolePolicy.can(widget.role, AppCapability.editSoapPlan);

  bool get _canPrescribe =>
      RolePolicy.can(widget.role, AppCapability.prescribeMedication);

  bool get _canSetCheckup =>
      RolePolicy.can(widget.role, AppCapability.setNextCheckupDate);

  SoapFormLabels get _labels => SoapFormLabels(context.l10n);

  DateTime get _examinationDay {
    final raw = widget.examinationDate ?? DateTime.now();
    return DateTime(raw.year, raw.month, raw.day);
  }

  @override
  void dispose() {
    _subjectiveController.dispose();
    _subjectiveDetailController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    _temperatureController.dispose();
    _weightController.dispose();
    _pulseController.dispose();
    _freeDiagnosisController.dispose();
    _planNoteController.dispose();
    _nextCheckupController.dispose();
    for (final entry in _prescriptions) {
      entry.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (_dirty) {
      return;
    }
    _dirty = true;
    widget.onDirtyChanged?.call(true);
  }

  void _markClean() {
    if (!_dirty) {
      return;
    }
    _dirty = false;
    widget.onDirtyChanged?.call(false);
  }

  void _handleChanged(String _) {
    if (_saving) {
      return;
    }
    _markDirty();
    _clearValidationState();
  }

  void _clearValidationState() {
    if (_validation == null &&
        _assessmentValidation == null &&
        _validatedData == null &&
        _saveError == null &&
        _savedData == null) {
      return;
    }
    setState(() {
      _validation = null;
      _assessmentValidation = null;
      _validatedData = null;
      _saveError = null;
      _savedData = null;
    });
  }

  void _addPrescription() {
    _markDirty();
    setState(() {
      _prescriptions.add(_PrescriptionEntry());
      _validation = null;
      _assessmentValidation = null;
      _validatedData = null;
    });
  }

  void _removePrescription(int index) {
    if (_prescriptions.length <= 1 || index >= _prescriptions.length) {
      return;
    }
    _markDirty();
    setState(() {
      final removed = _prescriptions.removeAt(index);
      removed.dispose();
      _validation = null;
      _assessmentValidation = null;
      _validatedData = null;
    });
  }

  Future<void> _pickNextCheckupDate() async {
    final today = _examinationDay;
    DateTime? current;
    try {
      current = DateCodec.parseDateOnly(_nextCheckupController.text.trim());
    } on FormatException {
      current = null;
    }
    var initialDate = current ?? today;
    if (initialDate.isBefore(today)) {
      initialDate = today;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
      helpText: context.l10n.soapPickNextCheckup,
    );
    if (picked == null || !mounted) {
      return;
    }
    _nextCheckupController.text = DateCodec.formatDateOnly(picked) ?? '';
    _markDirty();
    _clearValidationState();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    final result = SoapValidator.validate(
      l10n: l10n,
      subjectiveText: _subjectiveController.text,
      subjectiveDetailText: _subjectiveDetailController.text,
      systolicText: _systolicController.text,
      diastolicText: _diastolicController.text,
      temperatureText: _temperatureController.text,
      weightText: _weightController.text,
      pulseText: _pulseController.text,
    );
    final assessmentResult = SoapAssessmentPlanValidator.validate(
      l10n: l10n,
      role: widget.role,
      quickDiagnosis: _selectedQuickDiagnosis ?? '',
      freeDiagnosisText: _freeDiagnosisController.text,
      treatmentPlanText: _planNoteController.text,
      prescriptions: [for (final entry in _prescriptions) entry.toInput()],
      nextCheckupDateText: _nextCheckupController.text,
      examinationDate: _examinationDay,
    );
    setState(() {
      _validation = result;
      _assessmentValidation = assessmentResult;
      _validatedData = null;
    });
    if (!result.isValid || !assessmentResult.isValid) {
      return;
    }
    if (result.requiresExtremeConfirmation) {
      setState(() => _submitting = true);
      final confirmed = await _confirmExtremeValues(result.extremeWarnings);
      if (!mounted) {
        return;
      }
      setState(() => _submitting = false);
      if (confirmed != true) {
        return;
      }
    }
    final subjectiveObjective = result.data;
    final assessmentPlan = assessmentResult.data;
    if (subjectiveObjective == null || assessmentPlan == null || !mounted) {
      return;
    }
    final data = SoapFormData(
      subjectiveObjective: subjectiveObjective,
      assessmentPlan: assessmentPlan,
    );
    setState(() {
      _validatedData = data;
      _saveError = null;
      _savedData = null;
    });
    widget.onValidated?.call(data);
  }

  Future<void> _save() async {
    final data = _validatedData;
    final onSave = widget.onSave;
    if (data == null || onSave == null || _saving || _savedData != null) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await onSave(data);
      if (!mounted) {
        return;
      }
      _markClean();
      setState(() {
        _saving = false;
        _savedData = data;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _saveError = _labels.saveError;
      });
    }
  }

  Future<bool?> _confirmExtremeValues(List<SoapExtremeWarning> warnings) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;
        final labels = SoapFormLabels(dialogContext.l10n);
        return AlertDialog(
          key: const ValueKey<String>('soap-extreme-dialog'),
          icon: Icon(Icons.warning_amber_rounded, color: colorScheme.error),
          title: Text(labels.extremeDialogTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(labels.extremeDialogMessage),
                const SizedBox(height: 12),
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${labels.extremeWarning(warning)}',
                      key: ValueKey<String>(
                        'soap-extreme-warning-${warning.field.name}',
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey<String>('soap-extreme-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(labels.extremeCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('soap-extreme-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(labels.extremeConfirm),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final labels = SoapFormLabels(context.l10n);
    final validation = _validation;

    return Card(
      key: const ValueKey<String>('soap-form-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.edit_note_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    labels.sectionTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              labels.stageTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              labels.stageNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(
              icon: Icons.record_voice_over_outlined,
              title: labels.subjectiveSection,
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('soap-subjective'),
              controller: _subjectiveController,
              onChanged: _handleChanged,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: labels.complaintLabel,
                hintText: labels.complaintHint,
                errorText: validation?.subjectiveError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('soap-subjective-detail'),
              controller: _subjectiveDetailController,
              onChanged: _handleChanged,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: labels.complaintDetailLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.monitor_heart_outlined,
              title: labels.objectiveSection,
            ),
            const SizedBox(height: 4),
            Text(
              labels.vitalsNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            _ResponsiveFieldPair(
              first: _numberField(
                key: const ValueKey<String>('soap-systolic'),
                controller: _systolicController,
                label: labels.systolicLabel,
                errorText: validation?.systolicError,
                allowDecimal: false,
                textInputAction: TextInputAction.next,
              ),
              second: _numberField(
                key: const ValueKey<String>('soap-diastolic'),
                controller: _diastolicController,
                label: labels.diastolicLabel,
                errorText: validation?.diastolicError,
                allowDecimal: false,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(height: 12),
            _ResponsiveFieldPair(
              first: _numberField(
                key: const ValueKey<String>('soap-temperature'),
                controller: _temperatureController,
                label: labels.temperatureLabel,
                errorText: validation?.temperatureError,
                allowDecimal: true,
                textInputAction: TextInputAction.next,
              ),
              second: _numberField(
                key: const ValueKey<String>('soap-weight'),
                controller: _weightController,
                label: labels.weightLabel,
                errorText: validation?.weightError,
                allowDecimal: true,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(height: 12),
            _numberField(
              key: const ValueKey<String>('soap-pulse'),
              controller: _pulseController,
              label: labels.pulseLabel,
              errorText: validation?.pulseError,
              allowDecimal: false,
              textInputAction: TextInputAction.done,
            ),
            if (_canEditAssessment) ...[
              const SizedBox(height: 20),
              _buildAssessmentSection(context),
            ],
            if (_canEditPlan) ...[
              const SizedBox(height: 20),
              _buildPlanSection(context),
            ],
            if (!_canEditAssessment && !_canEditPlan) ...[
              const SizedBox(height: 20),
              _buildRoleRestrictedNotice(theme, colorScheme),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const ValueKey<String>('soap-submit'),
              onPressed: _submitting ? null : _submit,
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(labels.submitButton),
            ),
            if (_validatedData != null) ...[
              const SizedBox(height: 16),
              _ValidatedSummary(data: _validatedData!, role: widget.role),
            ],
            if (_validatedData != null && widget.onSave != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey<String>('soap-save'),
                onPressed: _saving || _savedData != null ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? labels.savingButton : labels.saveButton),
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _saveError!,
                  key: const ValueKey<String>('soap-save-error'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ],
              if (_savedData != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey<String>('soap-save-success'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 20,
                        color: colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              labels.saveSuccess,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              labels.saveImmutableNote,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAssessmentSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final labels = SoapFormLabels(context.l10n);
    final assessmentError = _assessmentValidation?.quickDiagnosisError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.medical_services_outlined,
          title: labels.assessmentSection,
        ),
        const SizedBox(height: 4),
        Text(
          labels.assessmentQuickHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final diagnosis in SoapAssessmentPlanValidator.quickDiagnoses)
              ChoiceChip(
                key: ValueKey<String>('soap-quick-diagnosis-$diagnosis'),
                label: Text(diagnosis),
                selected: _selectedQuickDiagnosis == diagnosis,
                onSelected: (selected) {
                  _markDirty();
                  setState(() {
                    _selectedQuickDiagnosis = selected ? diagnosis : null;
                    _validation = null;
                    _assessmentValidation = null;
                    _validatedData = null;
                  });
                },
              ),
          ],
        ),
        if (assessmentError != null) ...[
          const SizedBox(height: 6),
          Text(
            assessmentError,
            key: const ValueKey<String>('soap-quick-diagnosis-error'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('soap-free-diagnosis'),
          controller: _freeDiagnosisController,
          onChanged: _handleChanged,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: labels.freeDiagnosisLabel,
            hintText: labels.freeDiagnosisHint,
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final labels = SoapFormLabels(context.l10n);
    final prescriptionValidations =
        _assessmentValidation?.prescriptionValidations;
    final nextCheckupError = _assessmentValidation?.nextCheckupDateError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.assignment_outlined,
          title: labels.planSection,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('soap-plan-note'),
          controller: _planNoteController,
          onChanged: _handleChanged,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.newline,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: labels.planNoteLabel,
            hintText: labels.planNoteHint,
            border: OutlineInputBorder(),
          ),
        ),
        if (_canPrescribe) ...[
          const SizedBox(height: 16),
          Text(
            labels.prescriptionsTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            labels.prescriptionsEmptyNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (var index = 0; index < _prescriptions.length; index++) ...[
            _buildPrescriptionCard(
              context,
              index: index,
              validation:
                  prescriptionValidations != null &&
                      index < prescriptionValidations.length
                  ? prescriptionValidations[index]
                  : null,
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            key: const ValueKey<String>('soap-prescription-add'),
            onPressed: _addPrescription,
            icon: const Icon(Icons.add),
            label: Text(labels.addPrescription),
          ),
        ],
        if (_canSetCheckup) ...[
          const SizedBox(height: 16),
          Text(
            labels.appointmentSection,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey<String>('soap-next-checkup-date'),
            controller: _nextCheckupController,
            onChanged: _handleChanged,
            keyboardType: TextInputType.datetime,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: labels.nextCheckupLabel,
              hintText: labels.nextCheckupHint,
              errorText: nextCheckupError,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                key: const ValueKey<String>('soap-next-checkup-pick'),
                tooltip: labels.pickNextCheckup,
                onPressed: _pickNextCheckupDate,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPrescriptionCard(
    BuildContext context, {
    required int index,
    required SoapPrescriptionValidation? validation,
  }) {
    final theme = Theme.of(context);
    final labels = SoapFormLabels(context.l10n);
    final entry = _prescriptions[index];
    final errors = validation?.errors;
    return Container(
      key: ValueKey<String>('soap-prescription-card-$index'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${labels.prescriptionItemTitle} ${index + 1}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_prescriptions.length > 1)
                IconButton(
                  key: ValueKey<String>('soap-prescription-remove-$index'),
                  tooltip: labels.removePrescription,
                  onPressed: () => _removePrescription(index),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: ValueKey<String>('soap-prescription-medicine-$index'),
            controller: entry.medicineController,
            onChanged: _handleChanged,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: labels.medicineNameLabel,
              errorText: errors?.medicineNameError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: ValueKey<String>('soap-prescription-dosage-$index'),
            controller: entry.dosageController,
            onChanged: _handleChanged,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: labels.dosageLabel,
              errorText: errors?.dosageError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          _ResponsiveFieldPair(
            first: TextField(
              key: ValueKey<String>('soap-prescription-frequency-$index'),
              controller: entry.frequencyController,
              onChanged: _handleChanged,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: labels.frequencyLabel,
                errorText: errors?.frequencyError,
                border: const OutlineInputBorder(),
              ),
            ),
            second: TextField(
              key: ValueKey<String>('soap-prescription-duration-$index'),
              controller: entry.durationController,
              onChanged: _handleChanged,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: labels.durationLabel,
                errorText: errors?.durationError,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: ValueKey<String>('soap-prescription-reminder-times-$index'),
            controller: entry.reminderTimesController,
            onChanged: _handleChanged,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: labels.reminderTimesLabel,
              hintText: labels.reminderTimesHint,
              errorText: errors?.reminderTimesError,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleRestrictedNotice(ThemeData theme, ColorScheme colorScheme) {
    final labels = SoapFormLabels(context.l10n);
    return Container(
      key: const ValueKey<String>('soap-role-restricted'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  labels.roleRestrictedTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels.roleRestrictedMessage,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String? errorText,
    required bool allowDecimal,
    required TextInputAction textInputAction,
  }) {
    return TextField(
      key: key,
      controller: controller,
      onChanged: _handleChanged,
      keyboardType: TextInputType.numberWithOptions(
        decimal: allowDecimal,
        signed: true,
      ),
      textInputAction: textInputAction,
      decoration: InputDecoration(
        labelText: label,
        helperText: _labels.optionalHint,
        errorText: errorText,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _PrescriptionEntry {
  final TextEditingController medicineController = TextEditingController();
  final TextEditingController dosageController = TextEditingController();
  final TextEditingController frequencyController = TextEditingController();
  final TextEditingController durationController = TextEditingController();
  final TextEditingController reminderTimesController = TextEditingController();

  SoapPrescriptionInput toInput() {
    return SoapPrescriptionInput(
      medicineName: medicineController.text,
      dosage: dosageController.text,
      frequencyText: frequencyController.text,
      durationText: durationController.text,
      reminderTimesText: reminderTimesController.text,
    );
  }

  void dispose() {
    medicineController.dispose();
    dosageController.dispose();
    frequencyController.dispose();
    durationController.dispose();
    reminderTimesController.dispose();
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ResponsiveFieldPair extends StatelessWidget {
  const _ResponsiveFieldPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 12), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class _ValidatedSummary extends StatelessWidget {
  const _ValidatedSummary({required this.data, required this.role});

  final SoapFormData data;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final labels = SoapFormLabels(context.l10n);
    final subjectiveObjective = data.subjectiveObjective;
    final assessmentPlan = data.assessmentPlan;
    final showAssessment = RolePolicy.can(
      role,
      AppCapability.editSoapAssessment,
    );
    final showPlan = RolePolicy.can(role, AppCapability.editSoapPlan);

    return Container(
      key: const ValueKey<String>('soap-validated-summary'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 20,
                color: colorScheme.onSecondaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  labels.validatedTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SummaryRow(
            label: labels.l10n.soapSummaryComplaint,
            valueKey: const ValueKey<String>('soap-summary-subjective'),
            value: subjectiveObjective.subjective,
          ),
          if (subjectiveObjective.subjectiveDetail != null)
            _SummaryRow(
              label: labels.l10n.soapSummaryDetail,
              valueKey: const ValueKey<String>('soap-summary-detail'),
              value: subjectiveObjective.subjectiveDetail!,
            ),
          _SummaryRow(
            label: labels.l10n.soapSummaryBloodPressure,
            valueKey: const ValueKey<String>('soap-summary-blood-pressure'),
            value: labels.bloodPressure(
              subjectiveObjective.bloodPressureSystolic,
              subjectiveObjective.bloodPressureDiastolic,
            ),
          ),
          _SummaryRow(
            label: labels.l10n.soapSummaryTemperature,
            valueKey: const ValueKey<String>('soap-summary-temperature'),
            value: labels.temperature(subjectiveObjective.temperature),
          ),
          _SummaryRow(
            label: labels.l10n.soapSummaryWeight,
            valueKey: const ValueKey<String>('soap-summary-weight'),
            value: labels.weight(subjectiveObjective.weight),
          ),
          _SummaryRow(
            label: labels.l10n.soapSummaryPulse,
            valueKey: const ValueKey<String>('soap-summary-pulse'),
            value: labels.pulse(subjectiveObjective.pulse),
          ),
          if (showAssessment)
            _SummaryRow(
              label: labels.summaryDiagnosis,
              valueKey: const ValueKey<String>('soap-summary-diagnosis'),
              value: assessmentPlan.assessmentDiagnosis ?? labels.notFilled,
            ),
          if (showPlan && assessmentPlan.treatmentPlan != null)
            _SummaryRow(
              label: labels.summaryPlanNote,
              valueKey: const ValueKey<String>('soap-summary-plan-note'),
              value: assessmentPlan.treatmentPlan!,
            ),
          if (showPlan)
            _SummaryRow(
              label: labels.summaryPrescriptions,
              valueKey: const ValueKey<String>('soap-summary-prescriptions'),
              value: assessmentPlan.prescriptions.isEmpty
                  ? labels.summaryPrescriptionEmpty
                  : assessmentPlan.prescriptions
                        .map(
                          (item) => labels.l10n.soapPrescriptionSummary(
                            item.medicineName,
                            item.dosage,
                            item.frequencyPerDay,
                            item.durationDays,
                          ),
                        )
                        .join('; '),
            ),
          if (showPlan)
            _SummaryRow(
              label: labels.summaryNextCheckup,
              valueKey: const ValueKey<String>('soap-summary-next-checkup'),
              value:
                  DateCodec.formatDateOnly(assessmentPlan.nextCheckupDate) ??
                  labels.notFilled,
            ),
          const SizedBox(height: 8),
          Text(
            labels.validatedStageNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        '$label: $value',
        key: valueKey,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
