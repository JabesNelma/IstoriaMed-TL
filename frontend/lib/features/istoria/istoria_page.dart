import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';

import '../../app/providers/active_account_scope.dart';
import '../../app/providers/sync_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/istoria_entry.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/istoria_repository.dart';
import '../../data/sync/sync_controller.dart';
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
  SyncState? _lastSyncState;
  List<IstoriaEntry>? _entries;
  Object? _entriesError;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ActiveAccountScope.maybeOf(context);
    final activeId = controller?.activeUser?.id;
    final syncState = SyncScope.maybeOf(context)?.state;
    if (activeId == _loadedUserId) {
      if (controller != null &&
          activeId != null &&
          syncState == SyncState.success &&
          _lastSyncState != SyncState.success) {
        _loadTimeline(controller, activeId);
      }
      _lastSyncState = syncState;
      return;
    }
    _lastSyncState = syncState;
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
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return Semantics(
        label: l10n.istoriaSemantics,
        child: EmptyStateView(
          icon: Icons.history,
          title: l10n.istoriaTitle,
          message: l10n.istoriaNotLoadedMessage,
        ),
      );
    }

    final user = controller.activeUser;
    if (user == null) {
      if (controller.isLoading) {
        return LoadingStateView(message: l10n.loadingActiveAccount);
      }
      if (controller.error != null) {
        return ErrorStateView(
          message: l10n.activeAccountLoadError,
          onRetry: () {
            controller.load();
          },
        );
      }
      return Semantics(
        label: l10n.istoriaSemantics,
        child: EmptyStateView(
          icon: Icons.history,
          title: l10n.istoriaTitle,
          message: l10n.noActiveAccount,
        ),
      );
    }

    if (_loading) {
      return Semantics(
        label: l10n.istoriaSemantics,
        child: LoadingStateView(message: l10n.istoriaLoading),
      );
    }
    if (_entriesError != null) {
      return Semantics(
        label: l10n.istoriaSemantics,
        child: ErrorStateView(
          message: l10n.istoriaError,
          onRetry: () => _retry(controller),
        ),
      );
    }
    final entries = _entries;
    if (entries == null) {
      return Semantics(
        label: l10n.istoriaSemantics,
        child: LoadingStateView(message: l10n.istoriaLoading),
      );
    }
    if (entries.isEmpty) {
      return Semantics(
        label: l10n.istoriaSemantics,
        child: EmptyStateView(
          icon: Icons.history,
          title: l10n.istoriaEmptyTitle,
          message: l10n.istoriaEmptyMessage,
        ),
      );
    }

    return Semantics(
      label: l10n.istoriaSemantics,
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
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.istoriaSelfTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.istoriaCount(count),
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          l10n.istoriaActiveOnly,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
