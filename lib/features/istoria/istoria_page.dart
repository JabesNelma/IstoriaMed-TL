import 'package:flutter/material.dart';

import '../../app/providers/active_account_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/istoria_entry.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/istoria_repository.dart';
import 'istoria_detail_page.dart';
import 'widgets/istoria_timeline_item.dart';

/// Tab Istoria: timeline kronologis pemeriksaan milik akun aktif (terbaru
/// ke terlama) beserta akses ke detail read-only.
///
/// Hanya rekam medis dengan `patient_id` akun aktif yang ditampilkan.
class IstoriaPage extends StatefulWidget {
  const IstoriaPage({super.key});

  @override
  State<IstoriaPage> createState() => _IstoriaPageState();
}

class _IstoriaPageState extends State<IstoriaPage> {
  String? _loadedUserId;
  List<IstoriaEntry>? _entries;
  Object? _entriesError;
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
    _entries = null;
    _entriesError = null;
    _loading = activeId != null && controller != null;
    if (_loading) {
      _loadTimeline(controller!, activeId!);
    }
  }

  Future<void> _loadTimeline(
    ActiveAccountController controller,
    String userId,
  ) async {
    try {
      final entries = await IstoriaRepository(
        controller.database,
      ).loadTimelineForPatient(userId);
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _entries = entries;
        _entriesError = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _entriesError = error;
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
      _entriesError = null;
    });
    _loadTimeline(controller, userId);
  }

  Future<void> _openDetail(IstoriaEntry entry) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => IstoriaDetailPage(entry: entry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return Semantics(
        label: 'Halaman Istoria',
        child: const EmptyStateView(
          icon: Icons.history,
          title: 'Istoria',
          message:
              'Akun aktif belum dimuat. Jalankan aplikasi dari main agar '
              'riwayat pemeriksaan pribadi dapat ditampilkan.',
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
      return Semantics(
        label: 'Halaman Istoria',
        child: const EmptyStateView(
          icon: Icons.history,
          title: 'Istoria',
          message: 'Belum ada akun aktif yang dapat ditampilkan.',
        ),
      );
    }

    if (_loading) {
      return Semantics(
        label: 'Halaman Istoria',
        child: const LoadingStateView(message: 'Memuat riwayat pemeriksaan...'),
      );
    }
    if (_entriesError != null) {
      return Semantics(
        label: 'Halaman Istoria',
        child: ErrorStateView(
          message: 'Riwayat pemeriksaan gagal dimuat dari database lokal.',
          onRetry: () => _retry(controller),
        ),
      );
    }
    final entries = _entries;
    if (entries == null) {
      return Semantics(
        label: 'Halaman Istoria',
        child: const LoadingStateView(message: 'Memuat riwayat pemeriksaan...'),
      );
    }
    if (entries.isEmpty) {
      return Semantics(
        label: 'Halaman Istoria',
        child: const EmptyStateView(
          icon: Icons.history,
          title: 'Belum ada riwayat pemeriksaan',
          message:
              'Pemeriksaan yang tercatat untuk akun ini akan muncul di sini '
              'dari yang terbaru ke yang terlama.',
        ),
      );
    }

    return Semantics(
      label: 'Halaman Istoria',
      child: ListView.separated(
        key: const ValueKey<String>('istoria-timeline'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: entries.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _TimelineHeader(count: entries.length);
          }
          final entry = entries[index - 1];
          return IstoriaTimelineItem(
            entry: entry,
            onTap: () => _openDetail(entry),
          );
        },
      ),
    );
  }
}

class _TimelineHeader extends StatelessWidget {
  const _TimelineHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Istoria Pribadi',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$count pemeriksaan • terbaru ke terlama',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          'Hanya pemeriksaan milik akun aktif yang ditampilkan.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
