import 'package:flutter/material.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';

/// Halaman sementara tab Beranda sebelum fitur home pasien diimplementasikan.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Halaman Beranda',
      child: const EmptyStateView(
        icon: Icons.health_and_safety_outlined,
        title: 'Beranda',
        message:
            'Kartu identitas darurat, jadwal obat hari ini, dan jadwal '
            'kontrol akan tampil di sini.',
      ),
    );
  }
}
