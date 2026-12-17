import 'package:flutter/material.dart';

import '../localization/l10n.dart';

/// Empat tab utama aplikasi dengan urutan kiri ke kanan sesuai PRD 5.1.
///
/// Profil selalu berada paling kanan dan tidak boleh dipindahkan urutannya.
enum AppTab {
  home(icon: Icons.home_outlined, selectedIcon: Icons.home),
  istoria(icon: Icons.history, selectedIcon: Icons.history),
  notifications(
    icon: Icons.notifications_outlined,
    selectedIcon: Icons.notifications,
  ),
  profile(icon: Icons.person_outline, selectedIcon: Icons.person);

  const AppTab({required this.icon, required this.selectedIcon});

  final IconData icon;
  final IconData selectedIcon;
}

extension AppTabLocalization on AppTab {
  String label(AppLocalizations l10n) {
    return switch (this) {
      AppTab.home => l10n.tabHome,
      AppTab.istoria => l10n.tabIstoria,
      AppTab.notifications => l10n.tabNotifications,
      AppTab.profile => l10n.tabProfile,
    };
  }
}
