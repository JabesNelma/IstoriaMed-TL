import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/shell/app_shell.dart';
import 'package:istoriamed_tl/app/shell/app_tab.dart';
import 'package:istoriamed_tl/features/home/home_page.dart';
import 'package:istoriamed_tl/features/istoria/istoria_page.dart';
import 'package:istoriamed_tl/features/notifications/notifications_page.dart';
import 'package:istoriamed_tl/features/profile/profile_page.dart';

/// Shell navigasi dengan empat tab pasien: Beranda, Istoria, Notifikasi,
/// Profil.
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == AppTab.home.index,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedIndex != AppTab.home.index) {
          setState(() => _selectedIndex = AppTab.home.index);
        }
      },
      child: AppShell(
        body: IndexedStack(index: _selectedIndex, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: [
            for (final tab in AppTab.values)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
                tooltip: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}
