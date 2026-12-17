import 'package:flutter/material.dart' hide Notification;

import '../../app/localization/l10n.dart';

import '../../app/providers/active_account_scope.dart';
import '../../app/providers/sync_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/notification.dart';
import '../../data/providers/active_account_controller.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/reminder_scheduler.dart';
import '../../data/sync/sync_controller.dart';
import 'widgets/notification_card.dart';

/// Tab Notifikasi: daftar pengingat obat dan kontrol milik akun aktif.
///
/// Saat dimuat, jadwal reminder dari resep dan `next_checkup_date` dipastikan
/// sudah terbentuk secara idempotent, lalu daftar dibaca ulang dari database.
/// Pengingat ini bersifat dalam aplikasi (bukan push notification).
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, this.clock});

  /// Sumber waktu opsional untuk test deterministik.
  final DateTime Function()? clock;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String? _loadedUserId;
  SyncState? _lastSyncState;
  List<Notification>? _notifications;
  Object? _loadError;
  bool _loading = false;
  final Set<String> _completingIds = <String>{};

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
        _loadNotifications(controller, activeId);
      }
      _lastSyncState = syncState;
      return;
    }
    _lastSyncState = syncState;
    _loadedUserId = activeId;
    _notifications = null;
    _loadError = null;
    _completingIds.clear();
    _loading = activeId != null && controller != null;
    if (_loading) {
      _loadNotifications(controller!, activeId!);
    }
  }

  Future<void> _loadNotifications(
    ActiveAccountController controller,
    String userId,
  ) async {
    try {
      await ReminderScheduler(
        controller.database,
        clock: widget.clock,
      ).ensureScheduledForPatient(userId);
      final notifications = await NotificationRepository(
        controller.database,
      ).listByUser(userId);
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _notifications = notifications;
        _loadError = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _loadError = error;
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
      _loadError = null;
    });
    _loadNotifications(controller, userId);
  }

  Future<void> _markMedicationCompleted(
    ActiveAccountController controller,
    Notification notification,
  ) async {
    if (_completingIds.contains(notification.id)) {
      return;
    }
    setState(() => _completingIds.add(notification.id));
    try {
      final repository = NotificationRepository(
        controller.database,
        clock: widget.clock,
      );
      await repository.markCompleted(notification.id);
      final userId = controller.activeUser?.id;
      if (userId == null) {
        return;
      }
      final updated = await repository.listByUser(userId);
      if (!mounted || _loadedUserId != userId) {
        return;
      }
      setState(() {
        _notifications = updated;
        _completingIds.remove(notification.id);
      });
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(context.l10n.markTakenSuccess)));
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _completingIds.remove(notification.id));
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(context.l10n.markTakenError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = ActiveAccountScope.maybeOf(context);
    if (controller == null) {
      return Semantics(
        label: l10n.notificationsSemantics,
        child: EmptyStateView(
          icon: Icons.notifications_none,
          title: l10n.tabNotifications,
          message: l10n.notificationsNotLoadedMessage,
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
        label: l10n.notificationsSemantics,
        child: EmptyStateView(
          icon: Icons.notifications_none,
          title: l10n.tabNotifications,
          message: l10n.noActiveAccount,
        ),
      );
    }

    if (_loading) {
      return Semantics(
        label: l10n.notificationsSemantics,
        child: LoadingStateView(message: l10n.notificationsLoading),
      );
    }
    if (_loadError != null) {
      return Semantics(
        label: l10n.notificationsSemantics,
        child: ErrorStateView(
          message: l10n.notificationsError,
          onRetry: () => _retry(controller),
        ),
      );
    }
    final notifications = _notifications;
    if (notifications == null) {
      return Semantics(
        label: l10n.notificationsSemantics,
        child: LoadingStateView(message: l10n.notificationsLoading),
      );
    }
    if (notifications.isEmpty) {
      return Semantics(
        label: l10n.notificationsSemantics,
        child: EmptyStateView(
          icon: Icons.notifications_none,
          title: l10n.notificationsEmptyTitle,
          message: l10n.notificationsEmptyMessage,
        ),
      );
    }

    final ordered = _orderedNotifications(notifications);
    final pendingCount = notifications.where((n) => !n.isCompleted).length;
    final completedCount = notifications.length - pendingCount;

    return Semantics(
      label: l10n.notificationsSemantics,
      child: ListView.separated(
        key: const ValueKey<String>('notifications-list'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: ordered.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _NotificationsHeader(
              pendingCount: pendingCount,
              completedCount: completedCount,
            );
          }
          final notification = ordered[index - 1];
          return NotificationCard(
            notification: notification,
            isCompleting: _completingIds.contains(notification.id),
            onMarkMedicationCompleted: () =>
                _markMedicationCompleted(controller, notification),
          );
        },
      ),
    );
  }

  static List<Notification> _orderedNotifications(
    List<Notification> notifications,
  ) {
    final pending = <Notification>[];
    final completed = <Notification>[];
    for (final notification in notifications) {
      if (notification.isCompleted) {
        completed.add(notification);
      } else {
        pending.add(notification);
      }
    }
    pending.sort((a, b) {
      final byTime = a.scheduledTime.compareTo(b.scheduledTime);
      if (byTime != 0) {
        return byTime;
      }
      return a.id.compareTo(b.id);
    });
    completed.sort((a, b) {
      final byTime = b.scheduledTime.compareTo(a.scheduledTime);
      if (byTime != 0) {
        return byTime;
      }
      return a.id.compareTo(b.id);
    });
    return <Notification>[...pending, ...completed];
  }
}

class _NotificationsHeader extends StatelessWidget {
  const _NotificationsHeader({
    required this.pendingCount,
    required this.completedCount,
  });

  final int pendingCount;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.notificationsHeaderTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.notificationsSummary(pendingCount, completedCount),
          key: const ValueKey<String>('notifications-summary'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          key: const ValueKey<String>('notifications-inapp-notice'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.notificationsInAppNotice,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
