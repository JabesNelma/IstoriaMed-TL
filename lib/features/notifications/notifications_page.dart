import 'package:flutter/material.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';

/// Halaman sementara tab Notifikasi sebelum reminder lokal diimplementasikan.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Halaman Notifikasi',
      child: const EmptyStateView(
        icon: Icons.notifications_none,
        title: 'Notifikasi',
        message:
            'Pengingat obat dan jadwal kontrol dalam aplikasi akan tampil di '
            'sini.',
      ),
    );
  }
}
