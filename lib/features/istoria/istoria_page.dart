import 'package:flutter/material.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';

/// Halaman sementara tab Istoria sebelum timeline medis diimplementasikan.
class IstoriaPage extends StatelessWidget {
  const IstoriaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Halaman Istoria',
      child: const EmptyStateView(
        icon: Icons.history,
        title: 'Istoria',
        message:
            'Riwayat pemeriksaan pribadi pasien aktif akan tampil di sini.',
      ),
    );
  }
}
