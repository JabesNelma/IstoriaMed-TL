import 'dart:io';

import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/patient_registration/patient_registration_page.dart';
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
      'istoriamed_tl_registration_widget_test_',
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
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpRegistrationPage(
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
          home: const PatientRegistrationPage(),
        ),
      ),
    );
    await waitForDb(tester);
  }

  Future<void> pumpSearchPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: AppTheme.light,
          home: const PatientSearchPage(),
        ),
      ),
    );
    await waitForDb(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await waitForDb(tester);
  }

  testWidgets('pasien tidak dapat membuka form pendaftaran', (tester) async {
    await pumpRegistrationPage(tester);

    expect(
      find.byKey(const ValueKey<String>('patient-registration-denied')),
      findsOneWidget,
    );
    expect(find.text('Akses ditolak'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('patient-registration-name')),
      findsNothing,
    );
  });

  testWidgets('nama kosong, tanggal kosong, dan tanggal masa depan ditolak', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpRegistrationPage(tester);

    await tapKey(tester, 'patient-registration-save');
    expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
    expect(find.text('Tanggal lahir wajib diisi'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('patient-registration-birth-year')),
      findsNothing,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-registration-name')),
      'Pasien Masa Depan Demo',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-registration-birth-date')),
      '2999-01-01',
    );
    await tapKey(tester, 'patient-registration-save');
    expect(
      find.text('Tanggal lahir tidak boleh di masa depan'),
      findsOneWidget,
    );

    // Input tidak hilang saat validasi gagal.
    expect(find.text('Pasien Masa Depan Demo'), findsOneWidget);
    expect(find.text('2999-01-01'), findsOneWidget);

    final all = await tester.runAsync(
      () => UserRepository(appDatabase).findAll(),
    );
    expect(all!.where((u) => u.fullName == 'Pasien Masa Depan Demo'), isEmpty);
  });

  testWidgets(
    'pasien baru tanpa telepon tersimpan sebagai patient dari flow pencarian',
    (tester) async {
      await controller.switchToRole(UserRole.doctor);
      await pumpSearchPage(tester);

      await tapKey(tester, 'patient-search-register');
      expect(
        find.byKey(const ValueKey<String>('patient-registration-form')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-name')),
        'Ana Baru Demo',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-birth-date')),
        '2000-05-06',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-municipality')),
        'Dili',
      );
      // Telepon sengaja dikosongkan.
      await tapKey(tester, 'patient-registration-save');

      expect(
        find.byKey(
          const ValueKey<String>('patient-registration-success-dialog'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('patient-registration-success-name'),
              ),
            )
            .data,
        'Ana Baru Demo',
      );
      expect(find.text('Role: Pasien'), findsOneWidget);
      expect(find.text('Telepon: Tidak diisi'), findsOneWidget);

      await tapKey(tester, 'patient-registration-success-ok');

      expect(
        find.byKey(const ValueKey<String>('patient-search-name')),
        findsOneWidget,
      );
      expect(
        find.text('Pasien baru berhasil didaftarkan: Ana Baru Demo'),
        findsOneWidget,
      );
      expect(find.text('4 pasien ditemukan'), findsOneWidget);
      expect(find.text('Ana Baru Demo'), findsWidgets);

      final stored = await tester.runAsync(
        () => UserRepository(appDatabase).searchPatients(query: 'ana baru'),
      );
      expect(stored, hasLength(1));
      final patient = stored!.single;
      expect(patient.role, UserRole.patient);
      expect(patient.phone, isNull);
      expect(patient.birthDate, DateTime(2000, 5, 6));
      expect(patient.birthYear, 2000);
      expect(patient.municipality, 'Dili');

      // Akun aktif tetap dokter yang sedang login.
      expect(controller.role, UserRole.doctor);
      expect(controller.activeUserId, DemoFixtures.doctorId);
    },
  );

  testWidgets(
    'hanya tanggal lahir yang diminta dan birth_year diturunkan otomatis',
    (tester) async {
      await controller.switchToRole(UserRole.midwife);
      await pumpRegistrationPage(tester);

      expect(
        find.byKey(const ValueKey<String>('patient-registration-birth-year')),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-name')),
        'Domingos Baru Demo',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-birth-date')),
        '1980-08-15',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-phone')),
        '  ',
      );
      await tapKey(tester, 'patient-registration-save');

      expect(
        find.byKey(
          const ValueKey<String>('patient-registration-success-dialog'),
        ),
        findsOneWidget,
      );

      final stored = await tester.runAsync(
        () =>
            UserRepository(appDatabase).searchPatients(query: 'domingos baru'),
      );
      expect(stored, hasLength(1));
      expect(stored!.single.birthDate, DateTime(1980, 8, 15));
      expect(stored.single.birthYear, 1980);
      expect(stored.single.phone, isNull);
    },
  );

  testWidgets(
    'duplikasi memberi peringatan, tidak auto-merge, dan butuh konfirmasi',
    (tester) async {
      await controller.switchToRole(UserRole.nurse);
      await pumpRegistrationPage(tester);

      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-name')),
        'Maria da Costa Demo',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('patient-registration-birth-date')),
        '1998-04-12',
      );

      await tapKey(tester, 'patient-registration-save');
      expect(
        find.byKey(
          const ValueKey<String>('patient-registration-duplicate-dialog'),
        ),
        findsOneWidget,
      );
      expect(find.text('Kemungkinan duplikasi pasien'), findsOneWidget);

      // Batal: tidak ada data baru yang disimpan.
      await tapKey(tester, 'patient-registration-duplicate-cancel');
      await tester.pumpAndSettle();
      var patients = await tester.runAsync(
        () => UserRepository(appDatabase).findByRole(UserRole.patient),
      );
      expect(patients, hasLength(3));
      expect(
        find.byKey(const ValueKey<String>('patient-registration-form')),
        findsOneWidget,
      );

      // Tetap simpan: pasien baru dibuat tanpa menggabungkan data lama.
      await tapKey(tester, 'patient-registration-save');
      expect(
        find.byKey(
          const ValueKey<String>('patient-registration-duplicate-dialog'),
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'patient-registration-duplicate-continue');
      expect(
        find.byKey(
          const ValueKey<String>('patient-registration-success-dialog'),
        ),
        findsOneWidget,
      );

      patients = await tester.runAsync(
        () => UserRepository(appDatabase).findByRole(UserRole.patient),
      );
      expect(patients, hasLength(4));
      final original = patients!.firstWhere(
        (u) => u.id == DemoFixtures.patient1Id,
      );
      final created = patients.firstWhere(
        (u) =>
            u.id != DemoFixtures.patient1Id && u.fullName == original.fullName,
      );
      expect(original.id, isNot(created.id));
      expect(created.role, UserRole.patient);
      expect(created.birthDate, DateTime(1998, 4, 12));
      expect(created.phone, isNull);
    },
  );

  testWidgets('form pendaftaran tidak overflow di layar kecil', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    await controller.switchToRole(UserRole.doctor);
    await pumpRegistrationPage(tester, theme: AppTheme.dark);
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byKey(const ValueKey<String>('patient-registration-form')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
