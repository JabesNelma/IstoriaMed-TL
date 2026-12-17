import 'package:flutter/material.dart' hide Notification;

import '../../../app/localization/l10n.dart';

import '../../../core/widgets/sync_status_icon.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/notification.dart';
import '../notifications_labels.dart';

/// Kartu satu reminder obat atau kontrol dalam aplikasi.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.notification,
    this.isCompleting = false,
    this.onMarkMedicationCompleted,
  });

  final Notification notification;
  final bool isCompleting;
  final VoidCallback? onMarkMedicationCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final isMedication = notification.type == NotificationType.medication;
    final isCompleted = notification.isCompleted;
    final canCompleteMedication =
        isMedication && !isCompleted && onMarkMedicationCompleted != null;

    return Card(
      key: ValueKey<String>('notification-card-${notification.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? colorScheme.surfaceContainerHighest
                        : colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isMedication
                        ? Icons.medication_outlined
                        : Icons.event_available_outlined,
                    size: 22,
                    color: isCompleted
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        NotificationsLabels.type(l10n, notification.type),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification.title,
                        key: ValueKey<String>(
                          'notification-title-${notification.id}',
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              notification.body,
              key: ValueKey<String>('notification-body-${notification.id}'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    NotificationsLabels.dateTime(
                      l10n,
                      notification.scheduledTime,
                    ),
                    key: ValueKey<String>(
                      'notification-time-${notification.id}',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusChip(isCompleted: isCompleted),
                if (isCompleted)
                  Text(
                    NotificationsLabels.completedAt(
                      l10n,
                      notification.completedAt,
                    ),
                    key: ValueKey<String>(
                      'notification-completed-at-${notification.id}',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                SyncStatusIcon(
                  key: ValueKey<String>(
                    'sync-status-notification-${notification.id}',
                  ),
                  id: 'notification-${notification.id}',
                  status: notification.syncStatus,
                ),
                if (canCompleteMedication)
                  Semantics(
                    button: true,
                    enabled: !isCompleting,
                    label: l10n.notificationCompleteSemantics(
                      notification.title,
                    ),
                    onTap: isCompleting ? null : onMarkMedicationCompleted,
                    excludeSemantics: true,
                    child: FilledButton.tonalIcon(
                      key: ValueKey<String>(
                        'notification-complete-${notification.id}',
                      ),
                      onPressed: isCompleting
                          ? null
                          : onMarkMedicationCompleted,
                      icon: isCompleting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                      label: Text(l10n.markTaken),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isCompleted});

  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final statusLabel = NotificationsLabels.status(context.l10n, isCompleted);

    return Semantics(
      label: statusLabel,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isCompleted
              ? colorScheme.secondaryContainer
              : colorScheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCompleted ? Icons.check_circle_outline : Icons.pending_outlined,
              size: 14,
              color: isCompleted
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onTertiaryContainer,
            ),
            const SizedBox(width: 4),
            Text(
              statusLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isCompleted
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onTertiaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
