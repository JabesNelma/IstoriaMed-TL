import 'package:flutter/material.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/home_summary.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/home_repository.dart';
import 'widgets/emergency_identity_card.dart';
import 'widgets/medication_schedule_card.dart';
import 'widgets/next_checkup_card.dart';

/// Beranda pasien aktif: kartu identitas darurat (golongan darah/alergi),
/// jadwal obat hari ini, dan jadwal kontrol berikutnya dari database lokal.
///
/// Hanya data milik akun aktif yang ditampilkan; tidak ada data pasien lain
/// yang dicari tenaga medis yang boleh masuk ke halaman ini.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.clock});

  /// Sumber waktu opsional untuk test deterministik.
  final DateTime Function()? clock;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _loadedUserId;
  HomeSummary? _summary;
  Object? _summaryError;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ActiveAccountScope.maybeOf(context);
    final activeId = controller?.activeUser?.id;
    if (activeId == _loadedUserId) {
      return;
    }
    _loadedUserId = activeId;
    _summary = null;
    _summaryError = null;
    _loading = activeId != null && controller != null;
    if (_loading) {
      _loadSummary(controller!, activeId!);
    }
  }

  Future<void> _loadSummary(
    ActiveAccountController controller,
    String userId,
  ) async {
    try {
      final summary = await HomeRepository(
        controller.database,
        clock: widget.clock,
      ).loadSummaryForPatient(userId);
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _summary = summary;
        _summaryError = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _summaryError = error;
        _loading = false;
      });
    }
  }

  void _retry(ActiveAccountController controller) {
    final userId = controller.activeUser?.id;
    if (userId == null) {
      return;
    }
    setState(() {
      _loading = true;
      _summaryError = null;
    });
    _loadSummary(controller, userId);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return Semantics(
        label: 'Halaman Beranda',
        child: const EmptyStateView(
          icon: Icons.health_and_safety_outlined,
          title: 'Beranda',
          message:
              'Akun aktif belum dimuat. Jalankan aplikasi dari main agar '
              'ringkasan Beranda pasien dapat ditampilkan.',
        ),
      );
    }

    final user = controller.activeUser;
    if (user == null) {
      if (controller.isLoading) {
        return const LoadingStateView(message: 'Memuat akun aktif...');
      }
      if (controller.error != null) {
        return ErrorStateView(
          message: 'Akun aktif gagal dimuat dari database lokal.',
          onRetry: () {
            controller.load();
          },
        );
      }
      return const EmptyStateView(
        icon: Icons.health_and_safety_outlined,
        title: 'Beranda',
        message: 'Belum ada akun aktif yang dapat ditampilkan.',
      );
    }

    if (_loading) {
      return const LoadingStateView(message: 'Memuat ringkasan Beranda...');
    }
    if (_summaryError != null) {
      return ErrorStateView(
        message: 'Ringkasan Beranda gagal dimuat dari database lokal.',
        onRetry: () => _retry(controller),
      );
    }
    final summary = _summary;
    if (summary == null) {
      return const LoadingStateView(message: 'Memuat ringkasan Beranda...');
    }

    return Semantics(
      label: 'Halaman Beranda',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EmergencyIdentityCard(user: user),
            const SizedBox(height: 16),
            MedicationScheduleCard(summary: summary),
            const SizedBox(height: 16),
            NextCheckupCard(checkup: summary.nextCheckup),
          ],
        ),
      ),
    );
  }
}
