import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/app/providers/sync_scope.dart';
import 'package:istoriamed_tl/core/widgets/demo_badge.dart';

/// Kerangka dasar aplikasi: AppBar dengan indikator DEMO dan area konten aman.
class AppShell extends StatelessWidget {
  const AppShell({super.key, this.body, this.bottomNavigationBar});

  final Widget? body;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    final body = this.body;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          AppConstants.appName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Builder(
            builder: (context) {
              final sync = SyncScope.maybeOf(context);
              if (sync == null) {
                return const SizedBox.shrink();
              }
              return IconButton(
                key: const ValueKey<String>('sync-now-button'),
                tooltip: sync.isSyncing
                    ? context.l10n.syncNowSyncing
                    : context.l10n.syncNow,
                onPressed: sync.isSyncing ? null : () => sync.syncNow(),
                icon: sync.isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_sync_outlined),
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: DemoBadge()),
          ),
        ],
      ),
      body: SafeArea(child: body ?? const _ShellPlaceholder()),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

class _ShellPlaceholder extends StatelessWidget {
  const _ShellPlaceholder();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.medical_services_outlined,
                        size: 36,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      AppConstants.appName,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.shellPlaceholderMessage,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
