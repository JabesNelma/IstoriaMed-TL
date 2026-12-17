import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/policy/role_policy.dart';
import '../../core/utils/date_codec.dart';
import '../../core/widgets/demo_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/enums.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/user_repository.dart';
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
      helpText: 'Pilih tanggal lahir',
    );
    if (picked == null || !mounted) {
      return;
    }
    _birthDateController.text = DateCodec.formatDateOnly(picked) ?? '';
    if (_birthYearController.text.trim().isEmpty) {
      _birthYearController.text = picked.year.toString();
    }
  }

  Future<void> _submit(ActiveAccountController controller) async {
    if (_saving) {
      return;
    }
    final nameError = PatientRegistrationValidator.validateFullName(
      _nameController.text,
    );
    final birth = PatientRegistrationValidator.validateBirthInput(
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
        _submitError =
            'Pasien gagal disimpan ke database lokal. Periksa data lalu coba '
            'lagi.';
      });
    }
  }

  Future<bool?> _confirmDuplicate(List<User> duplicates) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          key: const ValueKey<String>('patient-registration-duplicate-dialog'),
          icon: const Icon(Icons.warning_amber_rounded),
          title: const Text(PatientRegistrationLabels.duplicateTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pasien dengan nama dan tanggal/tahun lahir yang sama sudah '
                  'tercatat. Periksa kembali untuk menghindari duplikasi. '
                  'Data tidak digabung otomatis.',
                ),
                const SizedBox(height: 12),
                for (final existing in duplicates)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${existing.fullName} '
                      '(${existing.birthDate != null ? '${existing.birthDate!.day.toString().padLeft(2, '0')}/${existing.birthDate!.month.toString().padLeft(2, '0')}/${existing.birthDate!.year}' : existing.birthYear ?? PatientRegistrationLabels.notRecorded})',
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
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const ValueKey<String>(
                'patient-registration-duplicate-continue',
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Tetap Simpan'),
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
        return AlertDialog(
          key: const ValueKey<String>('patient-registration-success-dialog'),
          icon: Icon(
            Icons.check_circle_outline,
            color: theme.colorScheme.primary,
          ),
          title: const Text(PatientRegistrationLabels.savedTitle),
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
              Text('Role: Pasien', style: theme.textTheme.bodyMedium),
              Text(
                'Telepon: ${patient.phone ?? 'Tidak diisi'}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Data tersimpan di database lokal perangkat.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            FilledButton(
              key: const ValueKey<String>('patient-registration-success-ok'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Selesai'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    final authorized = _canRegister(controller);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          PatientRegistrationLabels.title,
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
            : const EmptyStateView(
                key: ValueKey<String>('patient-registration-denied'),
                icon: Icons.lock_outline,
                title: 'Akses ditolak',
                message:
                    'Pendaftaran pasien baru hanya tersedia untuk dokter, '
                    'perawat, dan bidan.',
              ),
      ),
      bottomNavigationBar: authorized
          ? _buildSaveBar(context, controller!)
          : null,
    );
  }

  Widget _buildAuthorizedBody(
    BuildContext context,
    ActiveAccountController controller,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      key: const ValueKey<String>('patient-registration-form'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Daftarkan pasien baru. Nama lengkap serta tanggal lahir atau '
            'tahun lahir wajib diisi. Nomor telepon opsional sehingga pasien '
            'tanpa telepon tetap dapat didaftarkan.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey<String>('patient-registration-name'),
            controller: _nameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Nama lengkap *',
              hintText: 'Nama pasien',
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
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                    labelText: 'Tanggal lahir',
                    hintText: 'YYYY-MM-DD',
                    errorText: _birthDateError,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      key: const ValueKey<String>(
                        'patient-registration-birth-date-picker',
                      ),
                      tooltip: 'Pilih tanggal lahir',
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
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Tahun lahir',
                    hintText: 'cth: 1998',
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
            decoration: const InputDecoration(
              labelText: 'Jenis kelamin (opsional)',
              border: OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<Gender?>>[
              const DropdownMenuItem<Gender?>(
                value: null,
                child: Text(PatientRegistrationLabels.notRecorded),
              ),
              for (final gender in Gender.values)
                DropdownMenuItem<Gender?>(
                  value: gender,
                  child: Text(PatientRegistrationLabels.gender(gender)),
                ),
            ],
            onChanged: (value) => setState(() => _gender = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<BloodType?>(
            key: const ValueKey<String>('patient-registration-blood-type'),
            initialValue: _bloodType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Golongan darah (opsional)',
              border: OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<BloodType?>>[
              const DropdownMenuItem<BloodType?>(
                value: null,
                child: Text(PatientRegistrationLabels.notRecorded),
              ),
              for (final bloodType in BloodType.values)
                DropdownMenuItem<BloodType?>(
                  value: bloodType,
                  child: Text(PatientRegistrationLabels.bloodType(bloodType)),
                ),
            ],
            onChanged: (value) => setState(() => _bloodType = value),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-phone'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor telepon (opsional)',
              hintText: 'Boleh dikosongkan',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-allergies'),
            controller: _allergiesController,
            decoration: const InputDecoration(
              labelText: 'Alergi (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-municipality'),
            controller: _municipalityController,
            decoration: const InputDecoration(
              labelText: 'Município (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-postu'),
            controller: _postuController,
            decoration: const InputDecoration(
              labelText: 'Postu (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-suco'),
            controller: _sucoController,
            decoration: const InputDecoration(
              labelText: 'Suco (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('patient-registration-aldeia'),
            controller: _aldeiaController,
            decoration: const InputDecoration(
              labelText: 'Aldeia (opsional)',
              border: OutlineInputBorder(),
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
              label: Text(_saving ? 'Menyimpan…' : 'Simpan Pasien'),
            ),
          ],
        ),
      ),
    );
  }
}
