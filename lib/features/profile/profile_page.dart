import 'package:flutter/material.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';

/// Halaman sementara tab Profil sebelum profil sosial diimplementasikan.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Halaman Profil',
      child: const EmptyStateView(
        icon: Icons.person_outline,
        title: 'Profil',
        message:
            'Profil, badge role, dan pengaturan akun demo akan tampil di sini.',
      ),
    );
  }
}
