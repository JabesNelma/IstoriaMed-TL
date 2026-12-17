import 'package:flutter/material.dart';

import '../soap_form_labels.dart';
import '../soap_validator.dart';

/// Form SOAP tahap 1: bagian Subjective dan Objective.
///
/// Validasi dilakukan di [SoapValidator]. Nilai ekstrem memunculkan dialog
/// konfirmasi dan tidak dikoreksi otomatis. Semua input dipertahankan saat
/// validasi gagal. Penyimpanan ke database belum dilakukan pada tahap ini.
class SoapSubjectiveObjectiveForm extends StatefulWidget {
  const SoapSubjectiveObjectiveForm({super.key, this.onValidated});

  /// Dipanggil setelah input S/O valid (dan nilai ekstrem dikonfirmasi).
  final ValueChanged<SoapSubjectiveObjectiveData>? onValidated;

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

  SoapValidationResult? _validation;
  SoapSubjectiveObjectiveData? _validatedData;
  bool _submitting = false;

  @override
  void dispose() {
    _subjectiveController.dispose();
    _subjectiveDetailController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    _temperatureController.dispose();
    _weightController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _handleChanged(String _) {
    if (_validation == null && _validatedData == null) {
      return;
    }
    setState(() {
      _validation = null;
      _validatedData = null;
    });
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
    setState(() {
      _validation = result;
      _validatedData = null;
    });
    if (!result.isValid) {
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
    final data = result.data;
    if (data == null || !mounted) {
      return;
    }
    setState(() => _validatedData = data);
    widget.onValidated?.call(data);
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
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const ValueKey<String>('soap-submit'),
              onPressed: _submitting ? null : _submit,
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text(SoapFormLabels.submitButton),
            ),
            if (_validatedData != null) ...[
              const SizedBox(height: 16),
              _ValidatedSummary(data: _validatedData!),
            ],
          ],
        ),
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
  const _ValidatedSummary({required this.data});

  final SoapSubjectiveObjectiveData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
            value: data.subjective,
          ),
          if (data.subjectiveDetail != null)
            _SummaryRow(
              label: 'Deskripsi tambahan',
              valueKey: const ValueKey<String>('soap-summary-detail'),
              value: data.subjectiveDetail!,
            ),
          _SummaryRow(
            label: 'Tekanan darah',
            valueKey: const ValueKey<String>('soap-summary-blood-pressure'),
            value: SoapFormLabels.bloodPressure(
              data.bloodPressureSystolic,
              data.bloodPressureDiastolic,
            ),
          ),
          _SummaryRow(
            label: 'Suhu tubuh',
            valueKey: const ValueKey<String>('soap-summary-temperature'),
            value: SoapFormLabels.temperature(data.temperature),
          ),
          _SummaryRow(
            label: 'Berat badan',
            valueKey: const ValueKey<String>('soap-summary-weight'),
            value: SoapFormLabels.weight(data.weight),
          ),
          _SummaryRow(
            label: 'Denyut nadi',
            valueKey: const ValueKey<String>('soap-summary-pulse'),
            value: SoapFormLabels.pulse(data.pulse),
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
