import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/localization/l10n.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/biometric/biometric_service.dart';
import '../../core/biometric/local_auth_biometric_service.dart';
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
    this.biometricService,
  });

  /// Pemetaan token sidik jari dummy ke pasien demo; dapat diganti pada
  /// pengujian.
  final MockBiometricIdentifier biometricIdentifier;

  /// Verifikasi biometrik perangkat; dapat diganti pada pengujian.
  final BiometricService? biometricService;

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
  late final BiometricService _biometricService =
      widget.biometricService ?? LocalAuthBiometricService();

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
      _birthYearError = context.l10n.validationYearFormat;
      return null;
    }
    final year = int.parse(text);
    if (year < 1900 || year > 2200) {
      _birthYearError = context.l10n.validationYearRange;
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
      _birthDateError = context.l10n.validationDateFormat;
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
      helpText: context.l10n.pickBirthDate,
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
        biometricService: _biometricService,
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
        content: Text(context.l10n.newPatientRegistered(created.fullName)),
      ),
    );
    await _submitSearch(controller);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    final authorized = _canUseFlow(controller);

    return Scaffold(
      appBar: AppBar(
        title: Text(PatientSearchLabels.title(l10n)),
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
                key: ValueKey<String>('patient-search-denied'),
                icon: Icons.lock_outline,
                title: l10n.accessDeniedTitle,
                message: l10n.patientSearchDeniedMessage,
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
    final l10n = context.l10n;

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
                          PreExaminationLabels.simulatedBiometricTitle(l10n),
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
                    PreExaminationLabels.simulatedBiometricNote(l10n),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey<String>('patient-search-biometric'),
                    onPressed: () => _openBiometricIdentification(controller),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(l10n.biometricRunButton),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.patientSearchIntro,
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
              labelText: l10n.patientSearchNameLabel,
              hintText: l10n.patientSearchNameHint,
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
                    labelText: l10n.patientSearchBirthYearLabel,
                    hintText: l10n.patientSearchBirthYearHint,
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
                    labelText: l10n.patientSearchBirthDateLabel,
                    hintText: 'YYYY-MM-DD',
                    errorText: _birthDateError,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      key: const ValueKey<String>(
                        'patient-search-birth-date-picker',
                      ),
                      tooltip: l10n.pickBirthDate,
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
                label: Text(l10n.patientSearchSubmit),
              ),
              OutlinedButton.icon(
                key: const ValueKey<String>('patient-search-reset'),
                onPressed: () => _resetFilters(controller),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: Text(l10n.patientSearchReset),
              ),
              OutlinedButton.icon(
                key: const ValueKey<String>('patient-search-register'),
                onPressed: () => _openRegistration(controller),
                icon: const Icon(Icons.person_add_alt_1),
                label: Text(l10n.patientSearchRegister),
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
    final l10n = context.l10n;

    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: l10n.loadingPatientSearch,
            excludeSemantics: true,
            child: const CircularProgressIndicator(),
          ),
        ),
      );
    }
    if (_error != null) {
      return Semantics(
        liveRegion: true,
        child: Card(
          key: const ValueKey<String>('patient-search-error'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.patientSearchError,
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
                    label: Text(l10n.retry),
                  ),
                ),
              ],
            ),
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
                l10n.patientSearchEmpty,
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
          l10n.patientSearchCount(results.length),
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
                l10n.patientSearchAmbiguous,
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
    final l10n = context.l10n;

    final birthLabel = l10n.patientResultBirth(
      PatientSearchLabels.birthDate(l10n, patient.birthDate, patient.birthYear),
    );
    final genderLabel = l10n.patientResultGender(
      PatientSearchLabels.gender(l10n, patient.gender),
    );
    final idLabel = l10n.patientResultId(
      PatientSearchLabels.maskId(patient.id),
    );

    return Semantics(
      button: true,
      label: '${patient.fullName}. $birthLabel. $genderLabel. $idLabel',
      hint: l10n.patientResultOpenSemantics(patient.fullName),
      onTap: onTap,
      excludeSemantics: true,
      child: Card(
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
                      Text(birthLabel, style: theme.textTheme.bodySmall),
                      Text(genderLabel, style: theme.textTheme.bodySmall),
                      Text(
                        idLabel,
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
      ),
    );
  }
}
