import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../core/policy/role_policy.dart';
import '../patient_registration/patient_registration_page.dart';

/// Halaman Operasional/Admin: pintasan mendaftarkan pasien baru dan ringkasan
/// tanggung jawab admin non-klinis.
class AdminOverviewPage extends StatelessWidget {
  const AdminOverviewPage({super.key});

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
