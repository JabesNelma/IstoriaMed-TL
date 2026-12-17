import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/enums.dart';
import '../../data/models/medical_record.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/medical_record_repository.dart';
import '../../data/repositories/user_repository.dart';
import 'profile_labels.dart';
import 'widgets/biodata_card.dart';
import 'widgets/fingerprint_simulation_dialog.dart';
import 'widgets/history_summary_card.dart';
import 'widgets/profile_header.dart';
import 'widgets/qr_demo_dialog.dart';
import 'widgets/role_switcher_dialog.dart';

/// Profil gaya sosial untuk akun aktif: cover/avatar lokal, biodata, badge
/// role, ringkasan riwayat, QR demo aman, simulasi sidik jari, dan Switch Role
/// yang hanya tersedia pada build debug/demo.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.onOpenHistory,
    this.showRoleSwitcher = kDebugMode,
  });

  /// Aksi cepat menuju tab Istoria. Opsional agar halaman tetap dapat diuji
  /// secara mandiri.
  final VoidCallback? onOpenHistory;

  /// Switch Role hanya terlihat pada build debug/demo.
  final bool showRoleSwitcher;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _historyUserId;
  List<MedicalRecord>? _records;
  Object? _historyError;
  bool _historyLoading = false;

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
    if (!activeUser.isMedicalStaff) {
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
        onSimulate: () => _simulateFingerprint(controller, user),
      ),
    );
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
          content: Text('Akun demo aktif: ${ProfileLabels.role(selected)}'),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Gagal mengganti akun demo. Silakan coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return const EmptyStateView(
        icon: Icons.person_outline,
        title: 'Profil',
        message:
            'Akun aktif belum dimuat. Jalankan aplikasi dari main agar '
            'profil demo dapat ditampilkan.',
      );
    }

    final user = controller.activeUser;
    if (user == null) {
      if (controller.isLoading) {
        return const LoadingStateView(message: 'Memuat akun aktif...');
      }
      if (controller.error != null) {
        return ErrorStateView(
          message: 'Akun aktif gagal dimuat dari database lokal.',
          onRetry: () {
            controller.load();
          },
        );
      }
      return const EmptyStateView(
        icon: Icons.person_outline,
        title: 'Profil',
        message: 'Belum ada akun aktif yang dapat ditampilkan.',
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
                label: const Text('QR Code'),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey<String>('profile-fingerprint-button'),
                onPressed: () =>
                    _openFingerprintDialog(context, controller, user),
                icon: const Icon(Icons.fingerprint),
                label: const Text('Simulasi Sidik Jari'),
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
          ],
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
                    'Switch Role (SIMULASI)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Hanya tersedia pada build debug/demo. Role aktif saat ini: '
              '${ProfileLabels.role(currentRole)}.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey<String>('profile-role-switcher-button'),
              onPressed: onPressed,
              icon: const Icon(Icons.manage_accounts_outlined),
              label: const Text('Ganti Akun Demo'),
            ),
          ],
        ),
      ),
    );
  }
}
