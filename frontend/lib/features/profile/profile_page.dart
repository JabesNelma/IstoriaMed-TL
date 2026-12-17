import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../app/providers/auth_scope.dart';
import '../../app/providers/locale_scope.dart';
import '../../core/biometric/biometric_service.dart';
import '../../core/biometric/local_auth_biometric_service.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/enums.dart';
import '../../data/models/medical_record.dart';
import '../../data/auth/auth_controller.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/demo_reset_service.dart';
import '../../data/repositories/medical_record_repository.dart';
import '../../data/repositories/user_repository.dart';
import 'profile_labels.dart';
import 'widgets/biodata_card.dart';
import 'widgets/demo_reset_dialog.dart';
import 'widgets/fingerprint_simulation_dialog.dart';
import 'widgets/history_summary_card.dart';
import 'widgets/profile_header.dart';
import 'widgets/qr_demo_dialog.dart';
import 'widgets/role_switcher_dialog.dart';
import '../settings/settings_page.dart';

/// Profil gaya sosial untuk akun aktif: cover/avatar lokal, biodata, badge
/// role, ringkasan riwayat, QR demo aman, simulasi sidik jari, dan Switch Role
/// yang hanya tersedia pada build debug/demo.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.onOpenHistory,
    this.showRoleSwitcher = kDebugMode,
    this.biometricService,
  });

  /// Aksi cepat menuju tab Istoria. Opsional agar halaman tetap dapat diuji
  /// secara mandiri.
  final VoidCallback? onOpenHistory;

  /// Switch Role hanya terlihat pada build debug/demo.
  final bool showRoleSwitcher;

  /// Verifikasi biometrik perangkat; dapat diganti pada pengujian.
  final BiometricService? biometricService;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _historyUserId;
  List<MedicalRecord>? _records;
  Object? _historyError;
  bool _historyLoading = false;
  bool _resettingDemo = false;
  late final BiometricService _biometricService =
      widget.biometricService ?? LocalAuthBiometricService();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ActiveAccountScope.maybeOf(context);
    final activeId = controller?.activeUser?.id;
    if (activeId == _historyUserId) {
      return;
    }
    _historyUserId = activeId;
    _records = null;
    _historyError = null;
    _historyLoading = activeId != null && controller != null;
    if (_historyLoading) {
      _loadHistory(controller!, activeId!);
    }
  }

  Future<void> _loadHistory(
    ActiveAccountController controller,
    String userId,
  ) async {
    try {
      final records = await MedicalRecordRepository(
        controller.database,
      ).listByPatient(userId);
      if (!mounted || _historyUserId != userId) {
        return;
      }
      setState(() {
        _records = records;
        _historyError = null;
        _historyLoading = false;
      });
    } catch (error) {
      if (!mounted || _historyUserId != userId) {
        return;
      }
      setState(() {
        _historyError = error;
        _historyLoading = false;
      });
    }
  }

  void _retryHistory(ActiveAccountController controller) {
    final userId = controller.activeUser?.id;
    if (userId == null) {
      return;
    }
    setState(() {
      _historyLoading = true;
      _historyError = null;
    });
    _loadHistory(controller, userId);
  }

  Future<User?> _simulateFingerprint(
    ActiveAccountController controller,
    User activeUser,
  ) async {
    if (!activeUser.isDemo || activeUser.fingerprintToken == null) {
      return null;
    }
    final userRepository = UserRepository(controller.database);
    if (activeUser.role == UserRole.patient) {
      return userRepository.findByFingerprintToken(
        activeUser.fingerprintToken!,
      );
    }
    final demoPatients = await userRepository.findByRole(UserRole.patient);
    for (final patient in demoPatients) {
      if (patient.isDemo && patient.fingerprintToken != null) {
        return patient;
      }
    }
    return null;
  }

  Future<void> _openQrDialog(BuildContext context, User user) {
    return showDialog<void>(
      context: context,
      builder: (context) => QrDemoDialog(user: user),
    );
  }

  Future<void> _openFingerprintDialog(
    BuildContext context,
    ActiveAccountController controller,
    User user,
  ) {
    return showDialog<void>(
      context: context,
      builder: (context) => FingerprintSimulationDialog(
        biometricService: _biometricService,
        onSimulate: () => _simulateFingerprint(controller, user),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
  }

  Future<void> _openDemoReset(ActiveAccountController controller) async {
    if (_resettingDemo) {
      return;
    }
    final l10n = context.l10n;
    final localeController = LocaleScope.maybeOf(context);
    final confirmed = await showDemoResetDialog(context);
    if (!mounted || confirmed != true) {
      return;
    }
    setState(() => _resettingDemo = true);
    try {
      await DemoResetService(controller.database).resetToDemo();
      await controller.load();
      await localeController?.load();
      if (!mounted) {
        return;
      }
      final activeId = controller.activeUser?.id;
      if (activeId != null) {
        _historyUserId = activeId;
        _records = null;
        _historyError = null;
        _historyLoading = true;
        setState(() {});
        await _loadHistory(controller, activeId);
      }
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.demoResetSuccess)));
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.demoResetError)));
    } finally {
      if (mounted) {
        setState(() => _resettingDemo = false);
      }
    }
  }

  Future<void> _openRoleSwitcher(ActiveAccountController controller) async {
    final selected = await showDialog<UserRole>(
      context: context,
      builder: (context) => RoleSwitcherDialog(currentRole: controller.role),
    );
    if (!mounted || selected == null || selected == controller.role) {
      return;
    }
    try {
      await controller.switchToRole(selected);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.roleSwitchSuccess(
              ProfileLabels.role(context.l10n, selected),
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(context.l10n.roleSwitchError)));
    }
  }

  Future<void> _confirmLogout(BuildContext context, AuthController auth) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey<String>('profile-logout-dialog'),
        icon: const Icon(Icons.logout),
        title: Text(l10n.authLogoutConfirmTitle),
        content: Text(l10n.authLogoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey<String>('profile-logout-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.profileLogout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await auth.logout();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      this.context,
    )?.showSnackBar(SnackBar(content: Text(l10n.authLogoutSuccess)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return EmptyStateView(
        icon: Icons.person_outline,
        title: l10n.profileTitle,
        message: l10n.profileNotLoadedMessage,
      );
    }

    final user = controller.activeUser;
    if (user == null) {
      if (controller.isLoading) {
        return LoadingStateView(message: l10n.loadingActiveAccount);
      }
      if (controller.error != null) {
        return ErrorStateView(
          message: l10n.activeAccountLoadError,
          onRetry: () {
            controller.load();
          },
        );
      }
      return EmptyStateView(
        icon: Icons.person_outline,
        title: l10n.profileTitle,
        message: l10n.noActiveAccount,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileHeader(user: user),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey<String>('profile-qr-button'),
                onPressed: () => _openQrDialog(context, user),
                icon: const Icon(Icons.qr_code_2),
                label: Text(l10n.profileQrButton),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey<String>('profile-fingerprint-button'),
                onPressed: () =>
                    _openFingerprintDialog(context, controller, user),
                icon: const Icon(Icons.fingerprint),
                label: Text(l10n.profileFingerprintButton),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey<String>('profile-settings-button'),
                onPressed: () => _openSettings(context),
                icon: const Icon(Icons.settings_outlined),
                label: Text(l10n.settingsTitle),
              ),
            ],
          ),
          const SizedBox(height: 16),
          HistorySummaryCard(
            isLoading: _historyLoading,
            records: _records,
            error: _historyError,
            onRetry: () => _retryHistory(controller),
            onOpenHistory: widget.onOpenHistory,
          ),
          const SizedBox(height: 16),
          BiodataCard(user: user),
          if (widget.showRoleSwitcher) ...[
            const SizedBox(height: 16),
            _RoleSwitcherCard(
              currentRole: user.role,
              onPressed: () => _openRoleSwitcher(controller),
            ),
            const SizedBox(height: 16),
            _DemoResetCard(
              isResetting: _resettingDemo,
              onPressed: () => _openDemoReset(controller),
            ),
          ],
          Builder(
            builder: (context) {
              final auth = AuthScope.maybeOf(context);
              if (auth == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('profile-logout-button'),
                  onPressed: auth.isBusy
                      ? null
                      : () => _confirmLogout(context, auth),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.profileLogout),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RoleSwitcherCard extends StatelessWidget {
  const _RoleSwitcherCard({required this.currentRole, required this.onPressed});

  final UserRole currentRole;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.swap_horiz, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.profileRoleSwitcherTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.profileRoleSwitcherNotice(
                ProfileLabels.role(l10n, currentRole),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey<String>('profile-role-switcher-button'),
              onPressed: onPressed,
              icon: const Icon(Icons.manage_accounts_outlined),
              label: Text(l10n.profileRoleSwitcherButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoResetCard extends StatelessWidget {
  const _DemoResetCard({required this.isResetting, required this.onPressed});

  final bool isResetting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.restart_alt, size: 20, color: colorScheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.profileDemoResetTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.profileDemoResetNotice,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey<String>('profile-demo-reset-button'),
              onPressed: isResetting ? null : onPressed,
              icon: isResetting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.restart_alt),
              label: Text(
                isResetting
                    ? l10n.demoResetInProgress
                    : l10n.profileDemoResetButton,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
