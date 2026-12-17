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
import 'package:istoriamed_tl/core/biometric/biometric_service.dart';
import 'package:istoriamed_tl/features/examination/patient_examination_page.dart';
import 'package:istoriamed_tl/features/patient_search/patient_search_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_biometric_service.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_preexam_widget_test_',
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

  Future<User> loadPatient(WidgetTester tester, String id) async {
    final user = await tester.runAsync(
      () => UserRepository(appDatabase).requireById(id),
    );
    return user!;
  }

  Future<void> pumpExaminationPage(
    WidgetTester tester,
    User patient, {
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
          home: PatientExaminationPage(patient: patient),
        ),
      ),
    );
    await waitForDb(tester);
  }

  Future<void> pumpSearchPage(
    WidgetTester tester, {
    BiometricService? biometricService,
  }) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: AppTheme.light,
          home: PatientSearchPage(
            biometricService:
                biometricService ??
                FakeBiometricService(BiometricAuthResult.authenticated),
          ),
        ),
      ),
    );
    await waitForDb(tester);
  }

  testWidgets('alergi pasien terpilih tampil sebagai peringatan jelas', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    final patient = await loadPatient(tester, DemoFixtures.patient1Id);
    await pumpExaminationPage(tester, patient);

    expect(
      find.byKey(const ValueKey<String>('pre-exam-allergy-card')),
      findsOneWidget,
    );
    expect(find.text('Peringatan alergi'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('pre-exam-allergy-text')),
          )
          .data,
      'Penicillin (demo)',
    );
  });

  testWidgets('riwayat dan pemeriksa terdahulu hanya milik pasien terpilih', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    final patient1 = await loadPatient(tester, DemoFixtures.patient1Id);
    await pumpExaminationPage(tester, patient1);

    expect(
      find.byKey(
        ValueKey<String>('pre-exam-history-${DemoFixtures.record1Id}'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        ValueKey<String>('pre-exam-history-${DemoFixtures.record2Id}'),
      ),
      findsOneWidget,
    );
    // record3 milik patient2 tidak boleh bocor ke patient1.
    expect(
      find.byKey(
        ValueKey<String>('pre-exam-history-${DemoFixtures.record3Id}'),
      ),
      findsNothing,
    );

    expect(
      find.byKey(
        ValueKey<String>('pre-exam-examiner-${DemoFixtures.doctorId}'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('pre-exam-examiner-${DemoFixtures.nurseId}')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        ValueKey<String>('pre-exam-examiner-${DemoFixtures.midwifeId}'),
      ),
      findsNothing,
    );
    expect(find.textContaining(DemoFixtures.doctorName), findsWidgets);
    expect(find.textContaining(DemoFixtures.nurseName), findsWidgets);
    expect(find.text('Dokter • HNGV Dili'), findsOneWidget);
    expect(find.text('Perawat • Sentru Saúde Formosa'), findsOneWidget);
    expect(
      find.textContaining('Demam dan batuk sejak dua hari'),
      findsOneWidget,
    );
    expect(find.textContaining('ISPA (demo)'), findsOneWidget);

    // Urutan terbaru ke terlama: record2 (14/12) sebelum record1 (10/12).
    final newerTop = tester
        .getTopLeft(
          find.byKey(
            ValueKey<String>('pre-exam-history-${DemoFixtures.record2Id}'),
          ),
        )
        .dy;
    final olderTop = tester
        .getTopLeft(
          find.byKey(
            ValueKey<String>('pre-exam-history-${DemoFixtures.record1Id}'),
          ),
        )
        .dy;
    expect(newerTop, lessThan(olderTop));

    // Pasien kedua menampilkan riwayat Malaria miliknya sendiri saja.
    final patient2 = await loadPatient(tester, DemoFixtures.patient2Id);
    await pumpExaminationPage(tester, patient2);
    expect(
      find.byKey(
        ValueKey<String>('pre-exam-history-${DemoFixtures.record3Id}'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        ValueKey<String>('pre-exam-history-${DemoFixtures.record1Id}'),
      ),
      findsNothing,
    );
    expect(find.textContaining('Malaria (demo)'), findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('pre-exam-allergy-unknown')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('pre-exam-allergy-card')),
      findsNothing,
    );
    expect(find.text('Alergi belum diketahui'), findsOneWidget);
  });

  testWidgets(
    'pasien tanpa alergi diketahui dibedakan dari alergi belum diketahui',
    (tester) async {
      await controller.switchToRole(UserRole.doctor);
      final patient3 = await loadPatient(tester, DemoFixtures.patient3Id);
      await pumpExaminationPage(tester, patient3);

      expect(
        find.byKey(const ValueKey<String>('pre-exam-allergy-none')),
        findsOneWidget,
      );
      expect(find.text('Tidak ada alergi yang diketahui'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('pre-exam-allergy-unknown')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('pre-exam-allergy-card')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('pre-exam-history-empty')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('pre-exam-examiners-empty')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'sidik jari nyata memilih pasien demo terpeta dan fallback SIMULASI ada',
    (tester) async {
      await controller.switchToRole(UserRole.doctor);
      await pumpSearchPage(tester);

      final biometricCard = find.byKey(
        const ValueKey<String>('patient-search-biometric-card'),
      );
      expect(biometricCard, findsOneWidget);
      expect(
        find.descendant(
          of: biometricCard,
          matching: find.textContaining('SIMULASI'),
        ),
        findsWidgets,
      );

      final button = find.byKey(
        const ValueKey<String>('patient-search-biometric'),
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('biometric-identification-dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('biometric-simulation-label')),
        findsOneWidget,
      );
      expect(find.textContaining('SIMULASI'), findsWidgets);

      await tester.tap(
        find.byKey(const ValueKey<String>('biometric-authenticate')),
      );
      await waitForDb(tester);

      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('biometric-matched-patient-name'),
              ),
            )
            .data,
        'Maria da Costa Demo',
      );
      expect(find.textContaining('SIMULASI'), findsWidgets);

      await tester.tap(
        find.byKey(const ValueKey<String>('biometric-open-examination')),
      );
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
      expect(
        find.byKey(const ValueKey<String>('pre-exam-allergy-card')),
        findsOneWidget,
      );
      // Akun aktif tetap akun tenaga medis, bukan pasien terpilih.
      expect(controller.activeUserId, DemoFixtures.doctorId);
      expect(controller.role, UserRole.doctor);
    },
  );

  testWidgets('pasien tidak melihat tombol simulasi biometrik', (tester) async {
    await pumpSearchPage(tester);
    expect(
      find.byKey(const ValueKey<String>('patient-search-biometric')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('patient-search-biometric-card')),
      findsNothing,
    );
  });

  testWidgets('ringkasan pra-pemeriksaan tidak overflow di layar kecil', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    await controller.switchToRole(UserRole.doctor);
    final patient = await loadPatient(tester, DemoFixtures.patient1Id);
    await pumpExaminationPage(tester, patient, theme: AppTheme.dark);
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
