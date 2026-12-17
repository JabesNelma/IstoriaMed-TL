import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/localization/l10n.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/policy/role_policy.dart';
import '../../core/utils/date_codec.dart';
import '../../core/widgets/demo_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/unsaved_changes_dialog.dart';
import '../../data/models/enums.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/user_repository.dart';
import '../patient_search/patient_search_labels.dart';
import 'patient_registration_labels.dart';
import 'patient_registration_validator.dart';

/// Form pendaftaran pasien baru dari flow pemeriksaan.
///
/// Nama lengkap wajib, tanggal lahir dan/atau tahun lahir wajib diisi, biodata
/// lain opsional, dan telepon nullable. Role pasien baru selalu `patient`.
/// Kemungkinan duplikasi hanya memberi peringatan dan tidak melakukan merge
/// otomatis.
class PatientRegistrationPage extends StatefulWidget {
  const PatientRegistrationPage({super.key});

  @override
  State<PatientRegistrationPage> createState() =>
      _PatientRegistrationPageState();
}

class _PatientRegistrationPageState extends State<PatientRegistrationPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _birthDateController = TextEditingController();
  final TextEditingController _birthYearController = TextEditingController();
  final TextEditingController _allergiesController = TextEditingController();
  final TextEditingController _municipalityController = TextEditingController();
  final TextEditingController _postuController = TextEditingController();
  final TextEditingController _sucoController = TextEditingController();
  final TextEditingController _aldeiaController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  Gender? _gender;
  BloodType? _bloodType;
  String? _nameError;
  String? _birthDateError;
  String? _birthYearError;
  String? _birthGroupError;
  String? _submitError;
  bool _saving = false;
  bool _dirty = false;
  bool _saved = false;
  bool _allowPop = false;

  bool get _hasUnsavedChanges => _dirty && !_saved;

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _birthYearController.dispose();
    _allergiesController.dispose();
    _municipalityController.dispose();
    _postuController.dispose();
    _sucoController.dispose();
    _aldeiaController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool _canRegister(ActiveAccountController? controller) {
    final user = controller?.activeUser;
    if (user == null) {
      return false;
    }
    return RolePolicy.canAccessOtherPatients(user.role) &&
        RolePolicy.can(user.role, AppCapability.registerPatient);
  }

  Future<void> _pickBirthDate() async {
    DateTime? current;
    try {
      current = DateCodec.parseDateOnly(_birthDateController.text.trim());
    } on FormatException {
      current = null;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var initialDate = current ?? DateTime(2000, 1, 1);
    if (initialDate.isAfter(today)) {
      initialDate = today;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(PatientRegistrationValidator.minBirthYear),
      lastDate: today,
      helpText: context.l10n.pickBirthDate,
    );
    if (picked == null || !mounted) {
      return;
    }
    _birthDateController.text = DateCodec.formatDateOnly(picked) ?? '';
    if (_birthYearController.text.trim().isEmpty) {
      _birthYearController.text = picked.year.toString();
    }
    _markDirty();
  }

  void _markDirty() {
    if (_dirty) {
      return;
    }
    setState(() => _dirty = true);
  }

  Future<void> _confirmDiscardChanges() async {
    final discard = await showUnsavedChangesDialog(context);
    if (discard != true || !mounted) {
      return;
    }
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  Future<void> _submit(ActiveAccountController controller) async {
    if (_saving) {
      return;
    }
    final l10n = context.l10n;
    final nameError = PatientRegistrationValidator.validateFullName(
      l10n,
      _nameController.text,
    );
    final birth = PatientRegistrationValidator.validateBirthInput(
      l10n: l10n,
      birthDateText: _birthDateController.text,
      birthYearText: _birthYearController.text,
      today: DateTime.now(),
    );
    setState(() {
      _nameError = nameError;
      _birthDateError = birth.dateError;
      _birthYearError = birth.yearError;
      _birthGroupError = birth.groupError;
      _submitError = null;
    });
    if (nameError != null || !birth.isValid) {
      return;
    }

    setState(() => _saving = true);
    final repository = UserRepository(controller.database);
    try {
      final fullName = _nameController.text.trim();
      final duplicates = await repository.findPotentialDuplicates(
        fullName: fullName,
        birthDate: birth.birthDate,
        birthYear: birth.birthYear,
      );
      if (!mounted) {
        return;
      }
      if (duplicates.isNotEmpty) {
        final proceed = await _confirmDuplicate(duplicates);
        if (!mounted) {
          return;
        }
        if (proceed != true) {
          setState(() => _saving = false);
          return;
        }
      }

      final patient = await repository.registerPatient(
        fullName: fullName,
        birthDate: birth.birthDate,
        birthYear: birth.birthYear,
        gender: _gender,
        bloodType: _bloodType,
        allergies: PatientRegistrationValidator.normalizeOptionalText(
          _allergiesController.text,
        ),
        municipality: PatientRegistrationValidator.normalizeOptionalText(
          _municipalityController.text,
        ),
        postu: PatientRegistrationValidator.normalizeOptionalText(
          _postuController.text,
        ),
        suco: PatientRegistrationValidator.normalizeOptionalText(
          _sucoController.text,
        ),
        aldeia: PatientRegistrationValidator.normalizeOptionalText(
          _aldeiaController.text,
        ),
        phone: PatientRegistrationValidator.normalizeOptionalText(
          _phoneController.text,
        ),
      );
      if (!mounted) {
        return;
      }
      _saved = true;
      await _showSuccess(patient);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(patient);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _submitError = context.l10n.registrationSubmitError;
      });
    }
  }

  Future<bool?> _confirmDuplicate(List<User> duplicates) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final l10n = dialogContext.l10n;
        return AlertDialog(
          key: const ValueKey<String>('patient-registration-duplicate-dialog'),
          icon: const Icon(Icons.warning_amber_rounded),
          title: Text(PatientRegistrationLabels.duplicateTitle(l10n)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.registrationDuplicateMessage),
                const SizedBox(height: 12),
                for (final existing in duplicates)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${existing.fullName} '
                      '(${existing.birthDate != null ? PatientSearchLabels.birthDate(l10n, existing.birthDate, existing.birthYear) : existing.birthYear ?? PatientRegistrationLabels.notRecorded(l10n)})',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey<String>(
                'patient-registration-duplicate-cancel',
              ),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const ValueKey<String>(
                'patient-registration-duplicate-continue',
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.registrationDuplicateContinue),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showSuccess(User patient) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final l10n = dialogContext.l10n;
        return AlertDialog(
          key: const ValueKey<String>('patient-registration-success-dialog'),
          icon: Icon(
            Icons.check_circle_outline,
            color: theme.colorScheme.primary,
          ),
          title: Text(PatientRegistrationLabels.savedTitle(l10n)),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                patient.fullName,
                key: const ValueKey<String>(
                  'patient-registration-success-name',
                ),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.registrationRoleLine(l10n.rolePatient),
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                l10n.registrationPhoneLine(patient.phone ?? l10n.notFilled),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.registrationSavedLocal,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            FilledButton(
              key: const ValueKey<String>('patient-registration-success-ok'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.registrationDone),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    final authorized = _canRegister(controller);

    return PopScope(
      canPop: !authorized || !_hasUnsavedChanges || _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _allowPop || !authorized) {
          return;
        }
        _confirmDiscardChanges();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            PatientRegistrationLabels.title(l10n),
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
          child: authorized
              ? _buildAuthorizedBody(context, controller!)
              : EmptyStateView(
                  key: ValueKey<String>('patient-registration-denied'),
                  icon: Icons.lock_outline,
                  title: l10n.accessDeniedTitle,
                  message: l10n.registrationDeniedMessage,
                ),
        ),
        bottomNavigationBar: authorized
            ? _buildSaveBar(context, controller!)
            : null,
      ),
    );
  }

  Widget _buildAuthorizedBody(
    BuildContext context,
    ActiveAccountController controller,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return SingleChildScrollView(
      key: const ValueKey<String>('patient-registration-form'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.registrationIntro,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey<String>('patient-registration-name'),
            controller: _nameController,
            onChanged: (_) => _markDirty(),
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.registrationNameLabel,
              hintText: l10n.registrationNameHint,
              prefixIcon: const Icon(Icons.person_outline),
              errorText: _nameError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey<String>(
                    'patient-registration-birth-date',
                  ),
                  controller: _birthDateController,
                  onChanged: (_) => _markDirty(),
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                    labelText: l10n.patientSearchBirthDateLabel,
                    hintText: 'YYYY-MM-DD',
                    errorText: _birthDateError,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      key: const ValueKey<String>(
                        'patient-registration-birth-date-picker',
                      ),
                      tooltip: l10n.pickBirthDate,
                      onPressed: _pickBirthDate,
                      icon: const Icon(Icons.event_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const ValueKey<String>(
                    'patient-registration-birth-year',
                  ),
                  controller: _birthYearController,
                  onChanged: (_) => _markDirty(),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.patientSearchBirthYearLabel,
                    hintText: l10n.patientSearchBirthYearHint,
                    errorText: _birthYearError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (_birthGroupError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _birthGroupError!,
                key: const ValueKey<String>('patient-registration-birth-error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Gender?>(
            key: const ValueKey<String>('patient-registration-gender'),
            initialValue: _gender,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.registrationGenderLabel,
              border: const OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<Gender?>>[
              DropdownMenuItem<Gender?>(
                value: null,
                child: Text(PatientRegistrationLabels.notRecorded(l10n)),
              ),
              for (final gender in Gender.values)
                DropdownMenuItem<Gender?>(
                  value: gender,
                  child: Text(PatientRegistrationLabels.gender(l10n, gender)),
                ),
            ],
            onChanged: (value) {
              _dirty = true;
              setState(() => _gender = value);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<BloodType?>(
            key: const ValueKey<String>('patient-registration-blood-type'),
            initialValue: _bloodType,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.registrationBloodTypeLabel,
              border: const OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<BloodType?>>[
              DropdownMenuItem<BloodType?>(
                value: null,
                child: Text(PatientRegistrationLabels.notRecorded(l10n)),
              ),
              for (final bloodType in BloodType.values)
                DropdownMenuItem<BloodType?>(
                  value: bloodType,
                  child: Text(
                    PatientRegistrationLabels.bloodType(l10n, bloodType),
                  ),
                ),
            ],
            onChanged: (value) {
              _dirty = true;
              setState(() => _bloodType = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-phone'),
            controller: _phoneController,
            onChanged: (_) => _markDirty(),
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.registrationPhoneLabel,
              hintText: l10n.registrationPhoneHint,
              prefixIcon: const Icon(Icons.phone_outlined),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-allergies'),
            controller: _allergiesController,
            onChanged: (_) => _markDirty(),
            decoration: InputDecoration(
              labelText: l10n.registrationAllergiesLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-municipality'),
            controller: _municipalityController,
            onChanged: (_) => _markDirty(),
            decoration: InputDecoration(
              labelText: l10n.registrationMunicipalityLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-postu'),
            controller: _postuController,
            onChanged: (_) => _markDirty(),
            decoration: InputDecoration(
              labelText: l10n.registrationPostuLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-suco'),
            controller: _sucoController,
            onChanged: (_) => _markDirty(),
            decoration: InputDecoration(
              labelText: l10n.registrationSucoLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-aldeia'),
            controller: _aldeiaController,
            onChanged: (_) => _markDirty(),
            decoration: InputDecoration(
              labelText: l10n.registrationAldeiaLabel,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveBar(
    BuildContext context,
    ActiveAccountController controller,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_submitError != null) ...[
              Text(
                _submitError!,
                key: const ValueKey<String>(
                  'patient-registration-submit-error',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton.icon(
              key: const ValueKey<String>('patient-registration-save'),
              onPressed: _saving ? null : () => _submit(controller),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(
                _saving ? l10n.registrationSaving : l10n.registrationSave,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
