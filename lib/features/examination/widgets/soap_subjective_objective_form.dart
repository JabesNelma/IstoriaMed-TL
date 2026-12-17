import 'package:flutter/material.dart';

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

  bool get _canEditAssessment =>
      RolePolicy.can(widget.role, AppCapability.editSoapAssessment);

  bool get _canEditPlan =>
      RolePolicy.can(widget.role, AppCapability.editSoapPlan);

  bool get _canPrescribe =>
      RolePolicy.can(widget.role, AppCapability.prescribeMedication);

  bool get _canSetCheckup =>
      RolePolicy.can(widget.role, AppCapability.setNextCheckupDate);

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

  void _handleChanged(String _) {
    if (_saving) {
      return;
    }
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
      helpText: SoapFormLabels.pickNextCheckup,
    );
    if (picked == null || !mounted) {
      return;
    }
    _nextCheckupController.text = DateCodec.formatDateOnly(picked) ?? '';
    _clearValidationState();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    FocusScope.of(context).unfocus();
    final result = SoapValidator.validate(
      subjectiveText: _subjectiveController.text,
      subjectiveDetailText: _subjectiveDetailController.text,
      systolicText: _systolicController.text,
      diastolicText: _diastolicController.text,
      temperatureText: _temperatureController.text,
      weightText: _weightController.text,
      pulseText: _pulseController.text,
    );
    final assessmentResult = SoapAssessmentPlanValidator.validate(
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
        _saveError = SoapFormLabels.saveError;
      });
    }
  }

  Future<bool?> _confirmExtremeValues(List<SoapExtremeWarning> warnings) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;
        return AlertDialog(
          key: const ValueKey<String>('soap-extreme-dialog'),
          icon: Icon(Icons.warning_amber_rounded, color: colorScheme.error),
          title: const Text(SoapFormLabels.extremeDialogTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(SoapFormLabels.extremeDialogMessage),
                const SizedBox(height: 12),
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${SoapFormLabels.extremeWarning(warning)}',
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
              child: const Text(SoapFormLabels.extremeCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('soap-extreme-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(SoapFormLabels.extremeConfirm),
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
                    SoapFormLabels.sectionTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              SoapFormLabels.stageTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              SoapFormLabels.stageNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(
              icon: Icons.record_voice_over_outlined,
              title: SoapFormLabels.subjectiveSection,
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
                labelText: SoapFormLabels.complaintLabel,
                hintText: SoapFormLabels.complaintHint,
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
              decoration: const InputDecoration(
                labelText: SoapFormLabels.complaintDetailLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.monitor_heart_outlined,
              title: SoapFormLabels.objectiveSection,
            ),
            const SizedBox(height: 4),
            Text(
              'Semua tanda vital opsional. Isi hanya yang diukur.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            _ResponsiveFieldPair(
              first: _numberField(
                key: const ValueKey<String>('soap-systolic'),
                controller: _systolicController,
                label: SoapFormLabels.systolicLabel,
                errorText: validation?.systolicError,
                allowDecimal: false,
                textInputAction: TextInputAction.next,
              ),
              second: _numberField(
                key: const ValueKey<String>('soap-diastolic'),
                controller: _diastolicController,
                label: SoapFormLabels.diastolicLabel,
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
                label: SoapFormLabels.temperatureLabel,
                errorText: validation?.temperatureError,
                allowDecimal: true,
                textInputAction: TextInputAction.next,
              ),
              second: _numberField(
                key: const ValueKey<String>('soap-weight'),
                controller: _weightController,
                label: SoapFormLabels.weightLabel,
                errorText: validation?.weightError,
                allowDecimal: true,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(height: 12),
            _numberField(
              key: const ValueKey<String>('soap-pulse'),
              controller: _pulseController,
              label: SoapFormLabels.pulseLabel,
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
              label: const Text(SoapFormLabels.submitButton),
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
                label: Text(
                  _saving
                      ? SoapFormLabels.savingButton
                      : SoapFormLabels.saveButton,
                ),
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
                              SoapFormLabels.saveSuccess,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              SoapFormLabels.saveImmutableNote,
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
    final assessmentError = _assessmentValidation?.quickDiagnosisError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.medical_services_outlined,
          title: SoapFormLabels.assessmentSection,
        ),
        const SizedBox(height: 4),
        Text(
          SoapFormLabels.assessmentQuickHint,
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
          decoration: const InputDecoration(
            labelText: SoapFormLabels.freeDiagnosisLabel,
            hintText: SoapFormLabels.freeDiagnosisHint,
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final prescriptionValidations =
        _assessmentValidation?.prescriptionValidations;
    final nextCheckupError = _assessmentValidation?.nextCheckupDateError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.assignment_outlined,
          title: SoapFormLabels.planSection,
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
          decoration: const InputDecoration(
            labelText: SoapFormLabels.planNoteLabel,
            hintText: SoapFormLabels.planNoteHint,
            border: OutlineInputBorder(),
          ),
        ),
        if (_canPrescribe) ...[
          const SizedBox(height: 16),
          Text(
            SoapFormLabels.prescriptionsTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            SoapFormLabels.prescriptionsEmptyNote,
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
            label: const Text(SoapFormLabels.addPrescription),
          ),
        ],
        if (_canSetCheckup) ...[
          const SizedBox(height: 16),
          Text(
            SoapFormLabels.appointmentSection,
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
              labelText: SoapFormLabels.nextCheckupLabel,
              hintText: SoapFormLabels.nextCheckupHint,
              errorText: nextCheckupError,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                key: const ValueKey<String>('soap-next-checkup-pick'),
                tooltip: SoapFormLabels.pickNextCheckup,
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
                  '${SoapFormLabels.prescriptionItemTitle} ${index + 1}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_prescriptions.length > 1)
                IconButton(
                  key: ValueKey<String>('soap-prescription-remove-$index'),
                  tooltip: SoapFormLabels.removePrescription,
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
              labelText: SoapFormLabels.medicineNameLabel,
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
              labelText: SoapFormLabels.dosageLabel,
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
                labelText: SoapFormLabels.frequencyLabel,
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
                labelText: SoapFormLabels.durationLabel,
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
              labelText: SoapFormLabels.reminderTimesLabel,
              hintText: SoapFormLabels.reminderTimesHint,
              errorText: errors?.reminderTimesError,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleRestrictedNotice(ThemeData theme, ColorScheme colorScheme) {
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
                  SoapFormLabels.roleRestrictedTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  SoapFormLabels.roleRestrictedMessage,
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
        helperText: SoapFormLabels.optionalHint,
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
                  SoapFormLabels.validatedTitle,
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
            label: 'Keluhan utama',
            valueKey: const ValueKey<String>('soap-summary-subjective'),
            value: subjectiveObjective.subjective,
          ),
          if (subjectiveObjective.subjectiveDetail != null)
            _SummaryRow(
              label: 'Deskripsi tambahan',
              valueKey: const ValueKey<String>('soap-summary-detail'),
              value: subjectiveObjective.subjectiveDetail!,
            ),
          _SummaryRow(
            label: 'Tekanan darah',
            valueKey: const ValueKey<String>('soap-summary-blood-pressure'),
            value: SoapFormLabels.bloodPressure(
              subjectiveObjective.bloodPressureSystolic,
              subjectiveObjective.bloodPressureDiastolic,
            ),
          ),
          _SummaryRow(
            label: 'Suhu tubuh',
            valueKey: const ValueKey<String>('soap-summary-temperature'),
            value: SoapFormLabels.temperature(subjectiveObjective.temperature),
          ),
          _SummaryRow(
            label: 'Berat badan',
            valueKey: const ValueKey<String>('soap-summary-weight'),
            value: SoapFormLabels.weight(subjectiveObjective.weight),
          ),
          _SummaryRow(
            label: 'Denyut nadi',
            valueKey: const ValueKey<String>('soap-summary-pulse'),
            value: SoapFormLabels.pulse(subjectiveObjective.pulse),
          ),
          if (showAssessment)
            _SummaryRow(
              label: SoapFormLabels.summaryDiagnosis,
              valueKey: const ValueKey<String>('soap-summary-diagnosis'),
              value:
                  assessmentPlan.assessmentDiagnosis ??
                  SoapFormLabels.notFilled,
            ),
          if (showPlan && assessmentPlan.treatmentPlan != null)
            _SummaryRow(
              label: SoapFormLabels.summaryPlanNote,
              valueKey: const ValueKey<String>('soap-summary-plan-note'),
              value: assessmentPlan.treatmentPlan!,
            ),
          if (showPlan)
            _SummaryRow(
              label: SoapFormLabels.summaryPrescriptions,
              valueKey: const ValueKey<String>('soap-summary-prescriptions'),
              value: assessmentPlan.prescriptions.isEmpty
                  ? SoapFormLabels.summaryPrescriptionEmpty
                  : assessmentPlan.prescriptions
                        .map(
                          (item) =>
                              '${item.medicineName} (${item.dosage}, '
                              '${item.frequencyPerDay}x/hari, '
                              '${item.durationDays} hari)',
                        )
                        .join('; '),
            ),
          if (showPlan)
            _SummaryRow(
              label: SoapFormLabels.summaryNextCheckup,
              valueKey: const ValueKey<String>('soap-summary-next-checkup'),
              value:
                  DateCodec.formatDateOnly(assessmentPlan.nextCheckupDate) ??
                  SoapFormLabels.notFilled,
            ),
          const SizedBox(height: 8),
          Text(
            SoapFormLabels.validatedStageNote,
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
