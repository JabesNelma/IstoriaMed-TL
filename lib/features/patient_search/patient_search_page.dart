import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/policy/role_policy.dart';
import '../../core/utils/date_codec.dart';
import '../../core/widgets/demo_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/user_repository.dart';
import '../examination/mock_biometric_identifier.dart';
import '../examination/patient_examination_page.dart';
import '../examination/pre_examination_labels.dart';
import '../examination/widgets/biometric_identification_dialog.dart';
import '../patient_registration/patient_registration_page.dart';
import 'patient_search_labels.dart';

/// Flow pemeriksaan pasien tahap identifikasi: pencarian manual parsial nama,
/// filter tanggal/tahun lahir, daftar hasil, dan pemilihan pasien eksplisit.
///
/// Halaman ini hanya untuk tenaga medis. Pemilihan pasien membuka halaman
/// pemeriksaan terpisah dan tidak pernah mengganti akun aktif.
class PatientSearchPage extends StatefulWidget {
  const PatientSearchPage({
    super.key,
    this.biometricIdentifier = const MockBiometricIdentifier(),
  });

  /// Pemetaan mock sidik jari ke pasien demo; dapat diganti pada pengujian.
  final MockBiometricIdentifier biometricIdentifier;

  @override
  State<PatientSearchPage> createState() => _PatientSearchPageState();
}

class _PatientSearchPageState extends State<PatientSearchPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _birthYearController = TextEditingController();
  final TextEditingController _birthDateController = TextEditingController();

  bool _initialized = false;
  bool _loading = false;
  int _requestId = 0;
  String? _nameError;
  String? _birthYearError;
  String? _birthDateError;
  List<User>? _results;
  Object? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    _initialized = true;
    final controller = ActiveAccountScope.maybeOf(context);
    if (_canUseFlow(controller)) {
      _loading = true;
      _runSearch(controller!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthYearController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  bool _canUseFlow(ActiveAccountController? controller) {
    final user = controller?.activeUser;
    if (user == null) {
      return false;
    }
    return RolePolicy.canAccessOtherPatients(user.role) &&
        RolePolicy.can(user.role, AppCapability.createExamination);
  }

  int? _parseBirthYear() {
    final text = _birthYearController.text.trim();
    if (text.isEmpty) {
      return null;
    }
    if (!RegExp(r'^\d{4}$').hasMatch(text)) {
      _birthYearError = 'Tahun lahir harus 4 digit (1900–2200)';
      return null;
    }
    final year = int.parse(text);
    if (year < 1900 || year > 2200) {
      _birthYearError = 'Tahun lahir harus di antara 1900 dan 2200';
      return null;
    }
    return year;
  }

  DateTime? _parseBirthDate() {
    final text = _birthDateController.text.trim();
    if (text.isEmpty) {
      return null;
    }
    try {
      return DateCodec.parseDateOnly(text);
    } on FormatException {
      _birthDateError = 'Format tanggal harus YYYY-MM-DD';
      return null;
    }
  }

  Future<void> _submitSearch(ActiveAccountController controller) async {
    _nameError = null;
    _birthYearError = null;
    _birthDateError = null;
    final birthYear = _parseBirthYear();
    final birthDate = _parseBirthDate();
    if (_birthYearError != null || _birthDateError != null) {
      setState(() {});
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    await _runSearch(controller, birthYear: birthYear, birthDate: birthDate);
  }

  Future<void> _runSearch(
    ActiveAccountController controller, {
    int? birthYear,
    DateTime? birthDate,
  }) async {
    final requestId = ++_requestId;
    try {
      final users = await UserRepository(controller.database).searchPatients(
        query: _nameController.text,
        birthYear: birthYear,
        birthDate: birthDate,
      );
      if (!mounted || requestId != _requestId) {
        return;
      }
      setState(() {
        _results = users;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _pickBirthDate() async {
    DateTime? current;
    try {
      current = DateCodec.parseDateOnly(_birthDateController.text.trim());
    } on FormatException {
      current = null;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      helpText: 'Pilih tanggal lahir',
    );
    if (picked == null || !mounted) {
      return;
    }
    _birthDateController.text = DateCodec.formatDateOnly(picked) ?? '';
  }

  void _resetFilters(ActiveAccountController controller) {
    _nameController.clear();
    _birthYearController.clear();
    _birthDateController.clear();
    _nameError = null;
    _birthYearError = null;
    _birthDateError = null;
    _submitSearch(controller);
  }

  Future<void> _selectPatient(User patient) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientExaminationPage(patient: patient),
      ),
    );
  }

  Future<void> _openBiometricIdentification(
    ActiveAccountController controller,
  ) async {
    final selected = await showDialog<User>(
      context: context,
      builder: (context) => BiometricIdentificationDialog(
        onIdentify: () => widget.biometricIdentifier.identifyMappedDemoPatient(
          controller.database,
        ),
      ),
    );
    if (selected == null || !mounted) {
      return;
    }
    await _selectPatient(selected);
  }

  Future<void> _openRegistration(ActiveAccountController controller) async {
    final created = await Navigator.of(context).push<User>(
      MaterialPageRoute<User>(builder: (_) => const PatientRegistrationPage()),
    );
    if (created == null || !mounted) {
      return;
    }
    _nameController.clear();
    _birthYearController.clear();
    _birthDateController.clear();
    _nameError = null;
    _birthYearError = null;
    _birthDateError = null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const ValueKey<String>('patient-registration-snackbar'),
        content: Text('Pasien baru berhasil didaftarkan: ${created.fullName}'),
      ),
    );
    await _submitSearch(controller);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    final authorized = _canUseFlow(controller);

    return Scaffold(
      appBar: AppBar(
        title: const Text(PatientSearchLabels.title),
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
                key: ValueKey<String>('patient-search-denied'),
                icon: Icons.lock_outline,
                title: 'Akses ditolak',
                message:
                    'Flow pemeriksaan pasien hanya tersedia untuk dokter, '
                    'perawat, dan bidan.',
              ),
      ),
    );
  }

  Widget _buildAuthorizedBody(
    BuildContext context,
    ActiveAccountController controller,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            key: const ValueKey<String>('patient-search-biometric-card'),
            margin: EdgeInsets.zero,
            color: colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.fingerprint,
                        color: colorScheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          PreExaminationLabels.simulatedBiometricTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.onTertiaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    PreExaminationLabels.simulatedBiometricNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey<String>('patient-search-biometric'),
                    onPressed: () => _openBiometricIdentification(controller),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Jalankan Simulasi Sidik Jari'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Cari pasien berdasarkan nama parsial, tahun lahir, atau tanggal '
            'lahir. Data hanya berasal dari database lokal perangkat.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey<String>('patient-search-name'),
            controller: _nameController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submitSearch(controller),
            decoration: InputDecoration(
              labelText: 'Nama pasien',
              hintText: 'Ketik sebagian nama',
              prefixIcon: const Icon(Icons.person_search_outlined),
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
                  key: const ValueKey<String>('patient-search-birth-year'),
                  controller: _birthYearController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  onSubmitted: (_) => _submitSearch(controller),
                  decoration: InputDecoration(
                    labelText: 'Tahun lahir',
                    hintText: 'cth: 1998',
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    errorText: _birthYearError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('patient-search-birth-date'),
                  controller: _birthDateController,
                  keyboardType: TextInputType.datetime,
                  onSubmitted: (_) => _submitSearch(controller),
                  decoration: InputDecoration(
                    labelText: 'Tanggal lahir',
                    hintText: 'YYYY-MM-DD',
                    errorText: _birthDateError,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      key: const ValueKey<String>(
                        'patient-search-birth-date-picker',
                      ),
                      tooltip: 'Pilih tanggal lahir',
                      onPressed: _pickBirthDate,
                      icon: const Icon(Icons.event_outlined),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey<String>('patient-search-submit'),
                onPressed: () => _submitSearch(controller),
                icon: const Icon(Icons.search),
                label: const Text('Cari Pasien'),
              ),
              OutlinedButton.icon(
                key: const ValueKey<String>('patient-search-reset'),
                onPressed: () => _resetFilters(controller),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Reset'),
              ),
              OutlinedButton.icon(
                key: const ValueKey<String>('patient-search-register'),
                onPressed: () => _openRegistration(controller),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Daftarkan Pasien Baru'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildResults(context),
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Card(
        key: const ValueKey<String>('patient-search-error'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pencarian pasien gagal diakses dari database lokal.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final controller = ActiveAccountScope.of(context);
                    _submitSearch(controller);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final results = _results;
    if (results == null) {
      return const SizedBox.shrink();
    }
    if (results.isEmpty) {
      return Card(
        key: const ValueKey<String>('patient-search-empty'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                Icons.search_off,
                size: 40,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                'Tidak ada pasien yang cocok dengan pencarian atau filter.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${results.length} pasien ditemukan',
          key: const ValueKey<String>('patient-search-count'),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (results.length > 1) ...[
          const SizedBox(height: 8),
          Card(
            key: const ValueKey<String>('patient-search-ambiguous'),
            margin: EdgeInsets.zero,
            color: colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Beberapa pasien cocok. Pilih salah satu hasil secara '
                'eksplisit agar pasien yang diperiksa tidak ambigu.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        for (final patient in results) ...[
          _PatientResultCard(
            patient: patient,
            onTap: () => _selectPatient(patient),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _PatientResultCard extends StatelessWidget {
  const _PatientResultCard({required this.patient, required this.onTap});

  final User patient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey<String>('patient-result-${patient.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                foregroundColor: colorScheme.onPrimaryContainer,
                child: const Icon(Icons.person_outline),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.fullName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lahir: ${PatientSearchLabels.birthDate(patient.birthDate, patient.birthYear)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'Jenis kelamin: ${PatientSearchLabels.gender(patient.gender)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'ID: ${PatientSearchLabels.maskId(patient.id)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
