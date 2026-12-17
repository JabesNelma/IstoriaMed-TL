import 'package:flutter/material.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/policy/role_policy.dart';
import '../../core/widgets/demo_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/user.dart';
import '../../data/providers/active_account_controller.dart';
import '../patient_search/patient_search_labels.dart';
import 'widgets/pre_examination_summary.dart';

/// Halaman pemeriksaan untuk pasien yang dipilih dari hasil pencarian.
///
/// Pasien yang sedang diperiksa disimpan terpisah dari akun aktif. Halaman ini
/// tidak pernah memanggil `setActiveUser`, sehingga tab pribadi (Beranda,
/// Istoria, Notifikasi, Profil) tetap milik akun aktif.
class PatientExaminationPage extends StatelessWidget {
  const PatientExaminationPage({super.key, required this.patient});

  final User patient;

  bool _canUseFlow(ActiveAccountController? controller) {
    final user = controller?.activeUser;
    if (user == null) {
      return false;
    }
    return RolePolicy.canAccessOtherPatients(user.role) &&
        RolePolicy.can(user.role, AppCapability.createExamination);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    final authorized = _canUseFlow(controller);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pemeriksaan Pasien'),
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
                key: ValueKey<String>('examination-denied'),
                icon: Icons.lock_outline,
                title: 'Akses ditolak',
                message:
                    'Pemeriksaan pasien hanya tersedia untuk dokter, '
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
    final activeUser = controller.activeUser!;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            key: const ValueKey<String>('examination-selected-patient-card'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pasien yang diperiksa',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    patient.fullName,
                    key: const ValueKey<String>(
                      'examination-selected-patient-name',
                    ),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lahir: ${PatientSearchLabels.birthDate(patient.birthDate, patient.birthYear)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    'Jenis kelamin: ${PatientSearchLabels.gender(patient.gender)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    'ID: ${PatientSearchLabels.maskId(patient.id)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sesi pemeriksaan',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Akun aktif: ${activeUser.fullName} '
                    '(${PatientSearchLabels.maskId(activeUser.id)})',
                    key: const ValueKey<String>('examination-active-account'),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pasien yang diperiksa dipilih terpisah dan tidak '
                    'mengubah akun aktif. Tab pribadi tetap menampilkan data '
                    'akun aktif.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          PreExaminationSummary(patient: patient),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            color: colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Form SOAP akan tersedia pada tahap roadmap berikutnya.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
