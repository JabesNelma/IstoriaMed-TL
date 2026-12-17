import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_medical_nav_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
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

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: controller,
        showRoleSelectionOnStart: false,
        localeController: LocaleController(initialLocale: const Locale('id')),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tombol + hanya muncul untuk doctor, nurse, dan midwife', (
    tester,
  ) async {
    final plus = find.byKey(const ValueKey<String>('medical-exam-button'));

    await pumpApp(tester);
    expect(controller.role, UserRole.patient);
    expect(plus, findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    for (final role in <UserRole>[
      UserRole.doctor,
      UserRole.nurse,
      UserRole.midwife,
    ]) {
      await controller.switchToRole(role);
      await tester.pumpAndSettle();
      expect(
        plus,
        findsOneWidget,
        reason: 'Tombol + harus muncul untuk ${role.dbValue}',
      );
      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('medical-nav-home')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('medical-nav-profile')),
        findsOneWidget,
      );
    }

    await controller.switchToRole(UserRole.patient);
    await tester.pumpAndSettle();
    expect(plus, findsNothing);
  });

  testWidgets('tombol + membuka flow pencarian pasien untuk tenaga medis', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpApp(tester);

    final plus = find.byKey(const ValueKey<String>('medical-exam-button'));
    await tester.tap(plus);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('patient-search-name')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('patient-result-demo-patient-001')),
      findsOneWidget,
    );

    // Kembali ke shell; empat tab tetap dapat digunakan.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsOneWidget,
    );
  });

  testWidgets(
    'tab medis mempertahankan urutan dan membuka halaman yang benar',
    (tester) async {
      await controller.switchToRole(UserRole.midwife);
      await pumpApp(tester);

      final positions = <double>[
        tester
            .getCenter(find.byKey(const ValueKey<String>('medical-nav-home')))
            .dx,
        tester
            .getCenter(
              find.byKey(const ValueKey<String>('medical-nav-istoria')),
            )
            .dx,
        tester
            .getCenter(
              find.byKey(const ValueKey<String>('medical-exam-button')),
            )
            .dx,
        tester
            .getCenter(
              find.byKey(const ValueKey<String>('medical-nav-notifications')),
            )
            .dx,
        tester
            .getCenter(
              find.byKey(const ValueKey<String>('medical-nav-profile')),
            )
            .dx,
      ];
      expect(positions[0], lessThan(positions[1]));
      expect(positions[1], lessThan(positions[2]));
      expect(positions[2], lessThan(positions[3]));
      expect(positions[3], lessThan(positions[4]));

      await tester.tap(
        find.byKey(const ValueKey<String>('medical-nav-profile')),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pumpAndSettle();
      expect(find.text(DemoFixtures.midwifeName), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey<String>('medical-nav-home')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
