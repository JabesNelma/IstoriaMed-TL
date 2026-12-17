import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../app/providers/auth_scope.dart';
import '../../app/providers/sync_scope.dart';
import '../../core/policy/role_policy.dart';
import '../../core/widgets/sync_status_icon.dart';
import '../../data/api/api_client.dart';
import '../../data/models/enums.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/sync/sync_controller.dart';
import '../patient_registration/patient_registration_page.dart';

/// Halaman Operasional/Admin: statistik jumlah pasien dari backend
/// (`/patients/stats`), daftar pasien lokal dengan indikator sinkronisasi, dan
/// pintasan pendaftaran pasien baru (admin-only).
class AdminOverviewPage extends StatefulWidget {
  const AdminOverviewPage({super.key});

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  bool _started = false;
  bool _loading = false;
  SyncState? _lastSyncState;
  List<User> _patients = const <User>[];
  int? _totalPatients;
  bool _offlineFallback = false;
  bool _statsError = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ActiveAccountScope.maybeOf(context);
    final syncState = SyncScope.maybeOf(context)?.state;
    if (!_started) {
      _started = true;
      _lastSyncState = syncState;
      if (controller != null) {
        _load(controller);
      }
      return;
    }
    if (controller != null &&
        syncState == SyncState.success &&
        _lastSyncState != SyncState.success) {
      _load(controller);
    }
    _lastSyncState = syncState;
  }

  Future<void> _load(ActiveAccountController controller) async {
    final auth = AuthScope.maybeOf(context);
    setState(() {
      _loading = true;
      _statsError = false;
      _offlineFallback = false;
    });
    try {
      final patients = await UserRepository(
        controller.database,
      ).findByRole(UserRole.patient);
      int? serverTotal;
      var offline = false;
      var error = false;
      if (auth != null) {
        try {
          final response = await auth.api.getJson('/patients/stats');
          if (response is Map && response['totalPatients'] is int) {
            serverTotal = response['totalPatients'] as int;
          }
        } on ApiNetworkException {
          offline = true;
        } on ApiException {
          error = true;
        } catch (_) {
          error = true;
        }
      }
      if (!mounted) return;
      setState(() {
        _patients = patients;
        _totalPatients = serverTotal ?? patients.length;
        _offlineFallback = offline;
        _statsError = error;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _statsError = true;
      });
    }
  }

  Future<void> _openRegistration(BuildContext context) async {
    final controller = ActiveAccountScope.maybeOf(context);
    final role = controller?.activeUser?.role;
    if (role == null || !RolePolicy.can(role, AppCapability.registerPatient)) {
      return;
    }
    final l10n = context.l10n;
    final patient = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => const PatientRegistrationPage(),
      ),
    );
    if (!context.mounted || patient == null) {
      return;
    }
    if (controller != null) {
      await _load(controller);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.registrationSavedTitle)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return SingleChildScrollView(
      key: const ValueKey<String>('admin-overview-page'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.adminOverviewTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.adminOverviewSubtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            key: const ValueKey<String>('admin-stats-card'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.groups_outlined,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.adminStatsTitle,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          _loading
                              ? '…'
                              : '${_totalPatients ?? _patients.length}',
                          key: const ValueKey<String>('admin-stats-total'),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.adminStatsTotalPatients,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey<String>('admin-stats-refresh'),
                    tooltip: l10n.retry,
                    onPressed: () {
                      final controller = ActiveAccountScope.maybeOf(context);
                      if (controller != null) _load(controller);
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
          ),
          if (_offlineFallback) ...[
            const SizedBox(height: 6),
            Text(
              l10n.adminStatsOffline,
              key: const ValueKey<String>('admin-stats-offline'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (_statsError) ...[
            const SizedBox(height: 6),
            Text(
              l10n.adminStatsError,
              key: const ValueKey<String>('admin-stats-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.person_add_alt_1, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.adminOverviewRegisterTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.adminOverviewRegisterDescription,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey<String>(
                      'admin-register-patient-button',
                    ),
                    onPressed: () => _openRegistration(context),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text(l10n.adminOverviewRegisterButton),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.adminPatientsListTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (_patients.isEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.adminPatientsEmpty,
                  key: const ValueKey<String>('admin-patients-empty'),
                ),
              ),
            )
          else
            Column(
              key: const ValueKey<String>('admin-patients-list'),
              children: [
                for (final patient in _patients.take(20)) ...[
                  Card(
                    key: ValueKey<String>('admin-patient-item-${patient.id}'),
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(
                        patient.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        patient.birthDate == null
                            ? l10n.notRecorded
                            : patient.birthDate!.toIso8601String().substring(
                                0,
                                10,
                              ),
                      ),
                      trailing: SyncStatusIcon(
                        key: ValueKey<String>(
                          'sync-status-patient-${patient.id}',
                        ),
                        id: 'patient-${patient.id}',
                        status: patient.syncStatus,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          const SizedBox(height: 16),
          _InfoCard(
            icon: Icons.info_outline,
            text: l10n.adminOverviewPatientsNote,
          ),
          const SizedBox(height: 10),
          _InfoCard(
            icon: Icons.medical_information_outlined,
            text: l10n.adminOverviewConsultationsNote,
          ),
          const SizedBox(height: 10),
          _InfoCard(
            icon: Icons.inventory_2_outlined,
            text: l10n.adminOverviewStockNote,
          ),
          const SizedBox(height: 10),
          _InfoCard(
            icon: Icons.event_available_outlined,
            text: l10n.adminOverviewSchedulesNote,
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
