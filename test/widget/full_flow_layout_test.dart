import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/shell/app_tab.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _targetSizes = <Size>[Size(320, 480), Size(360, 640), Size(412, 915)];

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;
  late LocaleController localeController;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_full_layout_test_',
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
    localeController = LocaleController(initialLocale: const Locale('tet'));
  });

  tearDown(() async {
    localeController.dispose();
    controller.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 70)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> expectNoOverflow(WidgetTester tester, String context) async {
    await settle(tester);
    expect(tester.takeException(), isNull, reason: context);
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required ThemeMode themeMode,
  }) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        key: UniqueKey(),
        activeAccountController: controller,
        localeController: localeController,
        themeMode: themeMode,
        showRoleSelectionOnStart: false,
      ),
    );
    await expectNoOverflow(tester, 'pump app');
  }

  testWidgets('semua tab pasien dengan data tidak overflow pada layar target', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    final l10n = lookupAppLocalizations(const Locale('tet'));
    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final size in _targetSizes) {
        tester.view.physicalSize = size;
        await pumpApp(tester, themeMode: themeMode);

        for (final tab in AppTab.values) {
          if (tab != AppTab.home) {
            final label = tab.label(l10n);
            final destination = find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(label),
            );
            await tester.tap(destination);
            await expectNoOverflow(
              tester,
              'tab ${tab.name} pada $size (${themeMode.name})',
            );
          }
          expect(
            find.byKey(ValueKey<String>('tab-page-${tab.name}')),
            findsOneWidget,
          );
        }
      }
    }
  });

  testWidgets('flow tenaga medis tidak overflow pada layar target', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    await controller.switchToRole(UserRole.doctor);

    for (final size in _targetSizes) {
      tester.view.physicalSize = size;
      await pumpApp(tester, themeMode: ThemeMode.light);

      // Profil tenaga medis (badge role + role switcher).
      await tester.tap(
        find.byKey(const ValueKey<String>('medical-nav-profile')),
      );
      await expectNoOverflow(tester, 'profil dokter pada $size');

      await tester.tap(find.byKey(const ValueKey<String>('medical-nav-home')));
      await expectNoOverflow(tester, 'home dokter pada $size');

      await tester.tap(
        find.byKey(const ValueKey<String>('medical-exam-button')),
      );
      await expectNoOverflow(tester, 'pencarian pasien pada $size');
      expect(
        find.byKey(const ValueKey<String>('patient-search-name')),
        findsOneWidget,
      );

      final registerButton = find.byKey(
        const ValueKey<String>('patient-search-register'),
      );
      await tester.ensureVisible(registerButton);
      await tester.tap(registerButton);
      await expectNoOverflow(tester, 'form pendaftaran pada $size');
      expect(
        find.byKey(const ValueKey<String>('patient-registration-form')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await expectNoOverflow(tester, 'kembali dari pendaftaran pada $size');

      final resultCard = find.byKey(
        ValueKey<String>('patient-result-${DemoFixtures.patient1Id}'),
      );
      await tester.ensureVisible(resultCard);
      await tester.tap(resultCard);
      await expectNoOverflow(tester, 'halaman pemeriksaan pada $size');
      expect(
        find.byKey(const ValueKey<String>('soap-form-card')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await expectNoOverflow(tester, 'kembali dari pemeriksaan pada $size');
      await tester.binding.handlePopRoute();
      await expectNoOverflow(tester, 'kembali ke shell pada $size');
    }
  });
}
