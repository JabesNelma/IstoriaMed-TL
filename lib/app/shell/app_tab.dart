import 'package:flutter/material.dart';

/// Empat tab utama aplikasi dengan urutan kiri ke kanan sesuai PRD 5.1.
///
/// Profil selalu berada paling kanan dan tidak boleh dipindahkan urutannya.
enum AppTab {
  home(label: 'Beranda', icon: Icons.home_outlined, selectedIcon: Icons.home),
  istoria(label: 'Istoria', icon: Icons.history, selectedIcon: Icons.history),
  notifications(
    label: 'Notifikasi',
    icon: Icons.notifications_outlined,
    selectedIcon: Icons.notifications,
  ),
  profile(
    label: 'Profil',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
  );

  const AppTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
