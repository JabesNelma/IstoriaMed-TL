import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/localization/l10n.dart';
import '../../core/utils/date_codec.dart';
import '../../data/auth/auth_controller.dart';
import '../../data/models/enums.dart';

/// Halaman Welcome/Login/Register publik. Register hanya membuat role
/// `PATIENT` + profil pasien melalui backend `POST /auth/register`.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.authController});

  final AuthController authController;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _registerMode = false;
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _birthDateController = TextEditingController();
  final TextEditingController _allergiesController = TextEditingController();
  final TextEditingController _municipalityController = TextEditingController();
  final TextEditingController _postuController = TextEditingController();
  final TextEditingController _sucoController = TextEditingController();
  final TextEditingController _aldeiaController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _registerPasswordController =
      TextEditingController();
  Gender? _gender;
  BloodType? _bloodType;

  String? _identifierError;
  String? _passwordError;
  String? _fullNameError;
  String? _birthDateError;
  String? _emailError;
  String? _usernameError;
  String? _registerPasswordError;

  @override
  void dispose() {
    for (final controller in <TextEditingController>[
      _identifierController,
      _passwordController,
      _fullNameController,
      _birthDateController,
      _allergiesController,
      _municipalityController,
      _postuController,
      _sucoController,
      _aldeiaController,
      _phoneController,
      _emailController,
      _usernameController,
      _registerPasswordController,
    ]) {
      controller.dispose();
    }
    super.dispose();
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
    var initial = current ?? DateTime(2000, 1, 1);
    if (initial.isAfter(today)) initial = today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: context.l10n.pickBirthDate,
    );
    if (picked == null || !mounted) return;
    _birthDateController.text = DateCodec.formatDateOnly(picked) ?? '';
  }

  Future<void> _submitLogin() async {
    final l10n = context.l10n;
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    setState(() {
      _identifierError = identifier.isEmpty
          ? l10n.authValidationIdentifier
          : null;
      _passwordError = password.isEmpty ? l10n.authValidationPassword : null;
    });
    if (_identifierError != null || _passwordError != null) return;
    await widget.authController.login(
      identifier: identifier,
      password: password,
    );
  }

  Future<void> _submitRegister() async {
    final l10n = context.l10n;
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final password = _registerPasswordController.text;
    DateTime? birthDate;
    String? birthError;
    final birthText = _birthDateController.text.trim();
    if (birthText.isNotEmpty) {
      try {
        birthDate = DateCodec.parseDateOnly(birthText);
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        if (birthDate != null && birthDate.isAfter(today)) {
          birthError = l10n.authValidationBirthDateFuture;
        }
      } on FormatException {
        birthError = l10n.validationDateFormat;
      }
    }
    final emailValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    final usernameValid = RegExp(r'^[a-zA-Z0-9._-]{3,32}$').hasMatch(username);
    setState(() {
      _fullNameError = fullName.isEmpty ? l10n.authValidationFullName : null;
      _birthDateError = birthError;
      _emailError = emailValid ? null : l10n.authValidationEmail;
      _usernameError = usernameValid ? null : l10n.authValidationUsername;
      _registerPasswordError = password.length < 8
          ? l10n.authValidationPassword
          : null;
    });
    if (_fullNameError != null ||
        _birthDateError != null ||
        _emailError != null ||
        _usernameError != null ||
        _registerPasswordError != null) {
      return;
    }
    final ok = await widget.authController.register(
      RegisterRequest(
        email: email,
        username: username,
        password: password,
        fullName: fullName,
        birthDate: birthDate,
        gender: _gender?.dbValue,
        bloodType: _bloodType?.dbValue,
        allergies: _allergiesController.text,
        municipality: _municipalityController.text,
        postu: _postuController.text,
        suco: _sucoController.text,
        aldeia: _aldeiaController.text,
        phone: _phoneController.text,
      ),
    );
    if (!ok && mounted) {
      // Error ditampilkan lewat AuthController.errorKind di bawah.
      setState(() {});
    }
  }

  String? _errorMessage(AppLocalizations l10n) {
    return switch (widget.authController.errorKind) {
      AuthErrorKind.none => null,
      AuthErrorKind.invalidCredentials => l10n.authErrorInvalidCredentials,
      AuthErrorKind.conflict => l10n.authErrorConflict,
      AuthErrorKind.validation => l10n.authErrorValidation,
      AuthErrorKind.network => l10n.authErrorNetwork,
      AuthErrorKind.unauthorized => l10n.authErrorUnauthorized,
      AuthErrorKind.unknown => l10n.authErrorUnknown,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final l10n = context.l10n;
        final busy = widget.authController.isBusy;
        final error = _errorMessage(l10n);
        return Scaffold(
          key: const ValueKey<String>('auth-page'),
          appBar: AppBar(title: Text(l10n.authWelcomeTitle)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.health_and_safety_outlined,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.authWelcomeTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _registerMode
                        ? l10n.authRegisterSubtitle
                        : l10n.authWelcomeSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (error != null) ...[
                    Container(
                      key: const ValueKey<String>('auth-error'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        error,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_registerMode)
                    _buildRegisterForm(context, busy)
                  else
                    _buildLoginForm(context, busy),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoginForm(BuildContext context, bool busy) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey<String>('auth-login-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.authLoginTitle,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(l10n.authLoginSubtitle),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-identifier'),
          controller: _identifierController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.authIdentifierLabel,
            hintText: l10n.authIdentifierHint,
            prefixIcon: const Icon(Icons.person_outline),
            errorText: _identifierError,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-password'),
          controller: _passwordController,
          obscureText: true,
          onSubmitted: (_) => busy ? null : _submitLogin(),
          decoration: InputDecoration(
            labelText: l10n.authPasswordLabel,
            hintText: l10n.authPasswordHint,
            prefixIcon: const Icon(Icons.lock_outline),
            errorText: _passwordError,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const ValueKey<String>('auth-login-submit'),
          onPressed: busy ? null : _submitLogin,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: Text(busy ? l10n.authLoginLoading : l10n.authLoginButton),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.authNoAccountPrompt),
            TextButton(
              key: const ValueKey<String>('auth-open-register'),
              onPressed: busy
                  ? null
                  : () {
                      widget.authController.clearError();
                      setState(() => _registerMode = true);
                    },
              child: Text(l10n.authSwitchToRegister),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRegisterForm(BuildContext context, bool busy) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey<String>('auth-register-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.authRegisterTitle,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-full-name'),
          controller: _fullNameController,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l10n.authFullNameLabel,
            errorText: _fullNameError,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-birth-date'),
          controller: _birthDateController,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: l10n.authBirthDateLabel,
            hintText: 'YYYY-MM-DD',
            errorText: _birthDateError,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: l10n.pickBirthDate,
              onPressed: _pickBirthDate,
              icon: const Icon(Icons.event_outlined),
            ),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<Gender?>(
          key: const ValueKey<String>('auth-register-gender'),
          initialValue: _gender,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.authGenderLabel,
            border: const OutlineInputBorder(),
          ),
          items: <DropdownMenuItem<Gender?>>[
            const DropdownMenuItem<Gender?>(value: null, child: Text('-')),
            DropdownMenuItem<Gender?>(
              value: Gender.male,
              child: Text(l10n.genderMale),
            ),
            DropdownMenuItem<Gender?>(
              value: Gender.female,
              child: Text(l10n.genderFemale),
            ),
            DropdownMenuItem<Gender?>(
              value: Gender.other,
              child: Text(l10n.genderOther),
            ),
            DropdownMenuItem<Gender?>(
              value: Gender.unknown,
              child: Text(l10n.genderUnknown),
            ),
          ],
          onChanged: (value) => setState(() => _gender = value),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<BloodType?>(
          key: const ValueKey<String>('auth-register-blood-type'),
          initialValue: _bloodType,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.authBloodTypeLabel,
            border: const OutlineInputBorder(),
          ),
          items: <DropdownMenuItem<BloodType?>>[
            const DropdownMenuItem<BloodType?>(value: null, child: Text('-')),
            for (final type in BloodType.values)
              DropdownMenuItem<BloodType?>(
                value: type,
                child: Text(type.dbValue),
              ),
          ],
          onChanged: (value) => setState(() => _bloodType = value),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-allergies'),
          controller: _allergiesController,
          decoration: InputDecoration(
            labelText: l10n.authAllergiesLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-municipality'),
          controller: _municipalityController,
          decoration: InputDecoration(
            labelText: l10n.authMunicipalityLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-postu'),
          controller: _postuController,
          decoration: InputDecoration(
            labelText: l10n.authPostuLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-suco'),
          controller: _sucoController,
          decoration: InputDecoration(
            labelText: l10n.authSucoLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-aldeia'),
          controller: _aldeiaController,
          decoration: InputDecoration(
            labelText: l10n.authAldeiaLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-phone'),
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          inputFormatters: [LengthLimitingTextInputFormatter(32)],
          decoration: InputDecoration(
            labelText: l10n.authPhoneOptionalLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-email'),
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.authEmailLabel,
            errorText: _emailError,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-username'),
          controller: _usernameController,
          decoration: InputDecoration(
            labelText: l10n.authUsernameLabel,
            errorText: _usernameError,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('auth-register-password'),
          controller: _registerPasswordController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: l10n.authPasswordMinHint,
            errorText: _registerPasswordError,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const ValueKey<String>('auth-register-submit'),
          onPressed: busy ? null : _submitRegister,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: Text(
            busy ? l10n.authRegisterLoading : l10n.authRegisterButton,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.authHaveAccountPrompt),
            TextButton(
              key: const ValueKey<String>('auth-open-login'),
              onPressed: busy
                  ? null
                  : () {
                      widget.authController.clearError();
                      setState(() => _registerMode = false);
                    },
              child: Text(l10n.authSwitchToLogin),
            ),
          ],
        ),
      ],
    );
  }
}
