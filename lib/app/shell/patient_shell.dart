import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/shell/app_shell.dart';
import 'package:istoriamed_tl/app/shell/app_tab.dart';
import 'package:istoriamed_tl/app/shell/medical_bottom_bar.dart';
import 'package:istoriamed_tl/core/policy/role_policy.dart';
import 'package:istoriamed_tl/features/home/home_page.dart';
import 'package:istoriamed_tl/features/istoria/istoria_page.dart';
import 'package:istoriamed_tl/features/notifications/notifications_page.dart';
import 'package:istoriamed_tl/features/patient_search/patient_search_page.dart';
import 'package:istoriamed_tl/features/profile/profile_page.dart';

/// Shell navigasi utama.
///
/// - Pasien: empat tab Beranda, Istoria, Notifikasi, Profil.
/// - Tenaga medis: empat tab yang sama ditambah tombol `+` tengah untuk
///   membuka flow Pemeriksaan Pasien.
///
/// State tiap tab dipertahankan dengan [IndexedStack]. Tombol back Android
/// pada tab selain Beranda mengembalikan pengguna ke Beranda lebih dulu.
class PatientShell extends StatefulWidget {
  const PatientShell({super.key, this.initialTab = AppTab.home});

  final AppTab initialTab;

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  late int _selectedIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTab.index;
    _pages = <Widget>[
      const HomePage(key: ValueKey<String>('tab-page-home')),
      const IstoriaPage(key: ValueKey<String>('tab-page-istoria')),
      const NotificationsPage(key: ValueKey<String>('tab-page-notifications')),
      ProfilePage(
        key: const ValueKey<String>('tab-page-profile'),
        onOpenHistory: () {
          if (mounted) {
            setState(() => _selectedIndex = AppTab.istoria.index);
          }
        },
      ),
    ];
  }

  void _onDestinationSelected(int index) {
    if (index == _selectedIndex) {
      return;
    }
    setState(() => _selectedIndex = index);
  }

  Future<void> _openExaminationFlow() async {
    final controller = ActiveAccountScope.maybeOf(context);
    final user = controller?.activeUser;
    if (user == null ||
        !RolePolicy.canAccessOtherPatients(user.role) ||
        !RolePolicy.can(user.role, AppCapability.createExamination)) {
      return;
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PatientSearchPage()));
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    final user = controller?.activeUser;
    final isMedicalStaff =
        user != null &&
        RolePolicy.canAccessOtherPatients(user.role) &&
        RolePolicy.can(user.role, AppCapability.createExamination);

    final l10n = context.l10n;

    return PopScope(
      canPop: _selectedIndex == AppTab.home.index,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedIndex != AppTab.home.index) {
          setState(() => _selectedIndex = AppTab.home.index);
        }
      },
      child: AppShell(
        body: IndexedStack(index: _selectedIndex, children: _pages),
        bottomNavigationBar: isMedicalStaff
            ? MedicalBottomBar(
                selectedIndex: _selectedIndex,
                onTabSelected: _onDestinationSelected,
                onExaminationTap: _openExaminationFlow,
              )
            : NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _onDestinationSelected,
                destinations: [
                  for (final tab in AppTab.values)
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
