import 'dart:io';

import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/user.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/patient_search/patient_search_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_search_widget_test_',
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

  Future<void> waitForDb(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpSearchPage(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: theme ?? AppTheme.light,
          home: const PatientSearchPage(),
        ),
      ),
    );
    await waitForDb(tester);
  }

  Future<void> runSearch(WidgetTester tester, String buttonKey) async {
    await tester.ensureVisible(find.byKey(ValueKey<String>(buttonKey)));
    await tester.tap(find.byKey(ValueKey<String>(buttonKey)));
    await waitForDb(tester);
  }

  Finder resultById(String id) {
    return find.byKey(ValueKey<String>('patient-result-$id'));
  }

  testWidgets('pasien tidak dapat membuka flow pencarian', (tester) async {
    await pumpSearchPage(tester);

    expect(
      find.byKey(const ValueKey<String>('patient-search-denied')),
      findsOneWidget,
    );
    expect(find.text('Akses ditolak'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('patient-search-name')),
      findsNothing,
    );
    expect(resultById(DemoFixtures.patient1Id), findsNothing);
  });

  testWidgets('pencarian nama parsial, tahun lahir, dan tanggal lahir benar', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpSearchPage(tester);

    // Pencarian awal menampilkan seluruh pasien demo.
    expect(find.text('3 pasien ditemukan'), findsOneWidget);
    expect(resultById(DemoFixtures.patient1Id), findsOneWidget);
    expect(resultById(DemoFixtures.patient2Id), findsOneWidget);
    expect(resultById(DemoFixtures.patient3Id), findsOneWidget);
    expect(
      find.descendant(
        of: resultById(DemoFixtures.patient1Id),
        matching: find.textContaining('12 April 1998'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: resultById(DemoFixtures.patient1Id),
        matching: find.textContaining('demo••••-001'),
      ),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-search-name')),
      'mar',
    );
    await runSearch(tester, 'patient-search-submit');

    expect(find.text('1 pasien ditemukan'), findsOneWidget);
    expect(resultById(DemoFixtures.patient1Id), findsOneWidget);
    expect(resultById(DemoFixtures.patient2Id), findsNothing);
    expect(resultById(DemoFixtures.patient3Id), findsNothing);

    await runSearch(tester, 'patient-search-reset');
    expect(find.text('3 pasien ditemukan'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-search-birth-year')),
      '1954',
    );
    await runSearch(tester, 'patient-search-submit');
    expect(find.text('1 pasien ditemukan'), findsOneWidget);
    expect(resultById(DemoFixtures.patient2Id), findsOneWidget);
    expect(resultById(DemoFixtures.patient1Id), findsNothing);

    await runSearch(tester, 'patient-search-reset');
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-search-birth-date')),
      '2005-02-20',
    );
    await runSearch(tester, 'patient-search-submit');
    expect(find.text('1 pasien ditemukan'), findsOneWidget);
    expect(resultById(DemoFixtures.patient3Id), findsOneWidget);

    await runSearch(tester, 'patient-search-reset');
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-search-birth-year')),
      '1850',
    );
    await runSearch(tester, 'patient-search-submit');
    expect(
      find.text('Tahun lahir harus di antara 1900 dan 2200'),
      findsOneWidget,
    );

    await runSearch(tester, 'patient-search-reset');
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-search-birth-date')),
      '20-02-2005',
    );
    await runSearch(tester, 'patient-search-submit');
    expect(find.text('Format tanggal harus YYYY-MM-DD'), findsOneWidget);

    await runSearch(tester, 'patient-search-reset');
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-search-name')),
      'tidak-ada',
    );
    await runSearch(tester, 'patient-search-submit');
    expect(
      find.byKey(const ValueKey<String>('patient-search-empty')),
      findsOneWidget,
    );
  });

  testWidgets(
    'hasil ganda memerlukan pilihan eksplisit dan akun aktif tidak berubah',
    (tester) async {
      final timestamp = DateTime.utc(2026, 12, 17, 8, 0);
      await UserRepository(appDatabase).insert(
        User(
          id: 'patient-dup-maria',
          fullName: 'Maria da Costa Demo',
          birthDate: DateTime(1990, 1, 1),
          birthYear: 1990,
          gender: Gender.female,
          role: UserRole.patient,
          isDemo: true,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
      await controller.switchToRole(UserRole.doctor);

      await pumpSearchPage(tester);
      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-search-name')),
        'maria',
      );
      await runSearch(tester, 'patient-search-submit');

      expect(find.text('2 pasien ditemukan'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('patient-search-ambiguous')),
        findsOneWidget,
      );
      expect(resultById(DemoFixtures.patient1Id), findsOneWidget);
      expect(resultById('patient-dup-maria'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('examination-selected-patient-card')),
        findsNothing,
        reason: 'Hasil ganda tidak boleh membuka pasien secara otomatis',
      );

      await tester.ensureVisible(resultById('patient-dup-maria'));
      await tester.tap(resultById('patient-dup-maria'));
      await waitForDb(tester);

      expect(
        find.byKey(const ValueKey<String>('examination-selected-patient-card')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('examination-selected-patient-name'),
              ),
            )
            .data,
        'Maria da Costa Demo',
      );
      expect(find.textContaining('1 Januari 1990'), findsWidgets);

      // Akun aktif tetap dokter yang sedang login, bukan pasien terpilih.
      expect(controller.activeUserId, DemoFixtures.doctorId);
      expect(controller.role, UserRole.doctor);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('examination-active-account')),
            )
            .data,
        contains(DemoFixtures.doctorName),
      );
    },
  );

  testWidgets('pilih pasien lain tidak menukar data akun aktif', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.nurse);
    await pumpSearchPage(tester);

    await tester.ensureVisible(resultById(DemoFixtures.patient2Id));
    await tester.tap(resultById(DemoFixtures.patient2Id));
    await waitForDb(tester);

    expect(find.text('Domingos Freitas Demo'), findsWidgets);
    expect(controller.activeUserId, DemoFixtures.nurseId);
    expect(controller.activeUser!.fullName, DemoFixtures.nurseName);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('examination-active-account')),
          )
          .data,
      contains(DemoFixtures.nurseName),
    );
  });

  testWidgets(
    'flow pencarian dan halaman pasien tidak overflow di layar kecil',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 480);

      await controller.switchToRole(UserRole.doctor);
      await pumpSearchPage(tester, theme: AppTheme.dark);
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final result = resultById(DemoFixtures.patient1Id);
      await tester.ensureVisible(result);
      await tester.pumpAndSettle();
      await tester.tap(result);
      await waitForDb(tester);
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
