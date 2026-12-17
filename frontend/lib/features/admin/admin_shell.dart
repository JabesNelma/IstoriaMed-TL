import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../app/providers/active_account_scope.dart';
import '../../app/shell/app_shell.dart';
import '../../data/models/enums.dart';
import '../profile/profile_page.dart';
import 'admin_consultations_page.dart';
import 'admin_overview_page.dart';
import 'admin_schedules_page.dart';
import 'admin_stock_page.dart';

/// Tab shell admin rumah sakit dari kiri ke kanan.
enum AdminTab {
  overview(icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard),
  consultations(
    icon: Icons.medical_information_outlined,
    selectedIcon: Icons.medical_information,
  ),
  stock(icon: Icons.inventory_2_outlined, selectedIcon: Icons.inventory_2),
  schedules(
    icon: Icons.event_available_outlined,
    selectedIcon: Icons.event_available,
  ),
  profile(icon: Icons.person_outline, selectedIcon: Icons.person);

  const AdminTab({required this.icon, required this.selectedIcon});

  final IconData icon;
  final IconData selectedIcon;
}

extension AdminTabLocalization on AdminTab {
  String label(AppLocalizations l10n) {
    return switch (this) {
      AdminTab.overview => l10n.adminTabOverview,
      AdminTab.consultations => l10n.adminTabConsultations,
      AdminTab.stock => l10n.adminTabStock,
      AdminTab.schedules => l10n.adminTabSchedules,
      AdminTab.profile => l10n.tabProfile,
    };
  }
}

/// Shell navigasi role Admin Rumah Sakit.
///
/// Lima tab: Operasional, Konsultasi Hari Ini, Stok Obat, Jadwal Dokter,
/// Profil. Tidak ada tombol `+` pemeriksaan SOAP karena admin bukan tenaga
/// medis.
class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    this.initialTab = AdminTab.overview,
    this.clock,
  });

  final AdminTab initialTab;

  /// Sumber waktu opsional untuk test deterministik.
  final DateTime Function()? clock;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _selectedIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTab.index;
    _pages = <Widget>[
      const AdminOverviewPage(key: ValueKey<String>('admin-tab-page-overview')),
      AdminConsultationsPage(
        key: const ValueKey<String>('admin-tab-page-consultations'),
        clock: widget.clock,
      ),
      AdminStockPage(key: const ValueKey<String>('admin-tab-page-stock')),
      AdminSchedulesPage(
        key: const ValueKey<String>('admin-tab-page-schedules'),
        clock: widget.clock,
      ),
      const ProfilePage(key: ValueKey<String>('admin-tab-page-profile')),
    ];
  }

  void _onDestinationSelected(int index) {
    if (index == _selectedIndex) {
      return;
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    final isAdmin = controller?.role == UserRole.admin;
    final l10n = context.l10n;

    if (!isAdmin) {
      return const PatientShellFallback();
    }

    return PopScope(
      canPop: _selectedIndex == AdminTab.overview.index,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedIndex != AdminTab.overview.index) {
          setState(() => _selectedIndex = AdminTab.overview.index);
        }
      },
      child: AppShell(
        body: IndexedStack(index: _selectedIndex, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: [
            for (final tab in AdminTab.values)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label(l10n),
                tooltip: tab.label(l10n),
              ),
          ],
        ),
      ),
    );
  }
}

/// Fallback aman bila role aktif bukan admin saat [AdminShell] dirender.
///
/// Menampilkan state kosong tanpa SQL; shell pasien/tenaga medis tetap
/// ditangani oleh [RoleHomeShell].
class PatientShellFallback extends StatelessWidget {
  const PatientShellFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppShell(body: SizedBox.shrink());
  }
}
