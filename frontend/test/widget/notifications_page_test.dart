import 'dart:io';

import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/notifications/notifications_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedTime = DateTime(2026, 12, 17, 8, 0);
const _seededMedicationId = 'demo-notif-demo-rx-001-2026-12-17-0700';
const _seededCheckupId = 'demo-notif-checkup-demo-record-002';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_notifications_widget_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => _seedTime,
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    controller = ActiveAccountController(database: appDatabase);
    await controller.load();
  });

  tearDown(() async {
    controller.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> settleAsync(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpNotifications(
    WidgetTester tester, {
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: theme ?? AppTheme.light,
          home: Scaffold(body: NotificationsPage(clock: () => _seedTime)),
        ),
      ),
    );
    await settleAsync(tester);
  }

  testWidgets('daftar menampilkan reminder obat dan kontrol milik akun aktif', (
    tester,
  ) async {
    await pumpNotifications(tester);

    expect(find.text('Notifikasi & Pengingat'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('notifications-summary')),
          )
          .data,
      '17 belum selesai • 1 selesai',
    );
    expect(
      find.byKey(const ValueKey<String>('notifications-inapp-notice')),
      findsOneWidget,
    );
    expect(find.textContaining('bukan push notification'), findsOneWidget);

    expect(
      find.byKey(
        const ValueKey<String>('notification-card-$_seededMedicationId'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('notification-complete-$_seededMedicationId'),
      ),
      findsOneWidget,
    );
    expect(find.text('Sudah Diminum'), findsWidgets);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('notification-card-$_seededCheckupId')),
      240,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(
          const ValueKey<String>('notification-card-$_seededCheckupId'),
        ),
        matching: find.textContaining(DemoFixtures.nurseFacility),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('20 Desember 2026'), findsWidgets);

    // Data pasien lain tidak boleh tampil.
    expect(find.textContaining('Malaria'), findsNothing);
    expect(find.textContaining('Domingos'), findsNothing);
    expect(find.textContaining('Ana Soares'), findsNothing);
  });

  testWidgets(
    'aksi Sudah Diminum mengubah is_completed dan bertahan setelah restart',
    (tester) async {
      await pumpNotifications(tester);

      final repository = NotificationRepository(
        appDatabase,
        clock: () => _seedTime,
      );
      final before = await repository.findById(_seededMedicationId);
      expect(before!.isCompleted, isFalse);

      await tester.tap(
        find.byKey(
          const ValueKey<String>('notification-complete-$_seededMedicationId'),
        ),
      );
      await settleAsync(tester);

      expect(
        find.text('Pengingat obat ditandai sudah diminum.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('notifications-summary')),
            )
            .data,
        '16 belum selesai • 2 selesai',
      );
      expect(
        find.byKey(
          const ValueKey<String>('notification-complete-$_seededMedicationId'),
        ),
        findsNothing,
      );

      final after = await repository.findById(_seededMedicationId);
      expect(after!.isCompleted, isTrue);
      expect(after.completedAt, isNotNull);

      final totalBeforeRestart = await repository.listByUser(
        DemoFixtures.patient1Id,
      );

      // Simulasikan restart: lepas widget, tutup dan buka ulang database.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await appDatabase.close();
      await pumpNotifications(tester);

      final stored = await NotificationRepository(
        appDatabase,
      ).findById(_seededMedicationId);
      expect(stored!.isCompleted, isTrue);
      expect(stored.completedAt, isNotNull);
      expect(
        await NotificationRepository(
          appDatabase,
        ).listByUser(DemoFixtures.patient1Id),
        hasLength(totalBeforeRestart.length),
      );

      final card = find.byKey(
        const ValueKey<String>('notification-card-$_seededMedicationId'),
      );
      await tester.scrollUntilVisible(
        card,
        320,
        scrollable: find.byType(Scrollable),
        maxScrolls: 100,
      );
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('Selesai')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('notification-complete-$_seededMedicationId'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('membuka ulang layar tidak membuat reminder duplikat', (
    tester,
  ) async {
    final repository = NotificationRepository(appDatabase);
    final before = await repository.listByUser(DemoFixtures.patient1Id);

    await pumpNotifications(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpNotifications(tester);

    final after = await repository.listByUser(DemoFixtures.patient1Id);
    expect(after, hasLength(before.length));
  });

  testWidgets(
    'reminder kontrol dibuat dari next_checkup_date saat layar dibuka',
    (tester) async {
      final patient = await UserRepository(
        appDatabase,
      ).requireById(DemoFixtures.patient3Id);
      final doctor = await UserRepository(
        appDatabase,
      ).requireById(DemoFixtures.doctorId);
      await MedicalRecordRepository(
        appDatabase,
        clock: () => _seedTime,
      ).createExamination(
        id: 'record-checkup-ui-demo',
        patient: patient,
        examiner: doctor,
        subjective: 'Kontrol UI (demo)',
        nextCheckupDate: DateTime(2026, 12, 21),
        createdAt: DateTime.utc(2026, 12, 17, 8, 0),
      );
      await tester.runAsync(
        () => controller.setActiveUser(DemoFixtures.patient3Id),
      );

      await pumpNotifications(tester);

      const notificationId = 'notif-checkup-record-checkup-ui-demo';
      final card = find.byKey(
        const ValueKey<String>('notification-card-$notificationId'),
      );
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('Pengingat kontrol')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining(DemoFixtures.doctorFacility),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('notification-time-$notificationId'),
              ),
            )
            .data,
        '21 Desember 2026 • 09:00',
      );

      // Buka ulang layar tetap satu reminder kontrol.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await pumpNotifications(tester);
      final stored = await NotificationRepository(
        appDatabase,
      ).listByUser(DemoFixtures.patient3Id);
      expect(stored, hasLength(1));
      expect(stored.single.type.dbValue, 'checkup');
    },
  );

  testWidgets('akun tanpa reminder menampilkan empty state informatif', (
    tester,
  ) async {
    await tester.runAsync(
      () => controller.setActiveUser(DemoFixtures.patient2Id),
    );
    await pumpNotifications(tester);

    expect(find.text('Belum ada pengingat'), findsOneWidget);
    expect(find.textContaining('bukan push notification'), findsOneWidget);
    expect(find.textContaining('Paracetamol'), findsNothing);
    expect(find.textContaining('Penicillin'), findsNothing);
  });

  testWidgets('NotificationsPage menampilkan empty state tanpa akun aktif', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        theme: AppTheme.light,
        home: const Scaffold(body: NotificationsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.textContaining('Akun aktif belum dimuat'), findsOneWidget);
  });

  testWidgets('daftar notifikasi tidak overflow di layar kecil', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await pumpNotifications(tester, theme: theme);
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byKey(const ValueKey<String>('notifications-list')),
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byKey(const ValueKey<String>('notifications-list')),
        const Offset(0, 1200),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
