import 'package:flutter/material.dart';

import '../../app/localization/l10n.dart';
import '../../data/models/enums.dart';

/// Indikator status sinkronisasi gaya WhatsApp:
/// - pending: ikon jam (menunggu sinkronisasi)
/// - synced: centang dua biru (tersinkron)
/// - failed: ikon error dengan keterangan
class SyncStatusIcon extends StatelessWidget {
  const SyncStatusIcon({
    super.key,
    required this.status,
    this.id,
    this.errorDetail,
  });

  final SyncStatus status;
  final String? id;
  final String? errorDetail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final label = switch (status) {
      SyncStatus.pending => l10n.syncStatusPending,
      SyncStatus.synced => l10n.syncStatusSynced,
      SyncStatus.failed =>
        errorDetail == null || errorDetail!.isEmpty
            ? l10n.syncStatusFailed
            : '${l10n.syncStatusFailed}: $errorDetail',
    };
    final icon = switch (status) {
      SyncStatus.pending => Icons.schedule,
      SyncStatus.synced => Icons.done_all,
      SyncStatus.failed => Icons.error_outline,
    };
    final color = switch (status) {
      SyncStatus.pending => colorScheme.tertiary,
      SyncStatus.synced => Colors.blue,
      SyncStatus.failed => colorScheme.error,
    };
    return Semantics(
      label: label,
      child: Tooltip(
        message: label,
        child: Icon(
          icon,
          key: id == null ? null : ValueKey<String>('sync-icon-$id'),
          size: 18,
          color: color,
          semanticLabel: label,
        ),
      ),
    );
  }
}
