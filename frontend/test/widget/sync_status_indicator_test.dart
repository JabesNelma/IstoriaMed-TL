import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/core/widgets/sync_status_icon.dart';
import 'package:istoriamed_tl/data/models/enums.dart';

void main() {
  Future<void> pumpIcons(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: const Scaffold(
          body: Row(
            children: [
              SyncStatusIcon(
                key: ValueKey<String>('sync-status-pending'),
                id: 'pending',
                status: SyncStatus.pending,
              ),
              SyncStatusIcon(
                key: ValueKey<String>('sync-status-synced'),
                id: 'synced',
                status: SyncStatus.synced,
              ),
              SyncStatusIcon(
                key: ValueKey<String>('sync-status-failed'),
                id: 'failed',
                status: SyncStatus.failed,
                errorDetail: 'Forbidden',
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('indikator gaya WhatsApp: jam, centang dua biru, error', (
    tester,
  ) async {
    await pumpIcons(tester);
    final pendingIcon = tester.widget<Icon>(
      find.byKey(const ValueKey<String>('sync-icon-pending')),
    );
    expect(pendingIcon.icon, Icons.schedule);

    final syncedIcon = tester.widget<Icon>(
      find.byKey(const ValueKey<String>('sync-icon-synced')),
    );
    expect(syncedIcon.icon, Icons.done_all);
    expect(syncedIcon.color, Colors.blue);

    final failedIcon = tester.widget<Icon>(
      find.byKey(const ValueKey<String>('sync-icon-failed')),
    );
    expect(failedIcon.icon, Icons.error_outline);
    expect(find.byTooltip('Gagal sinkron: Forbidden'), findsOneWidget);
  });
}
