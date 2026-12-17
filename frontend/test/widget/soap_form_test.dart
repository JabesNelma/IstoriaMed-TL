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
import 'package:istoriamed_tl/features/examination/patient_examination_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_soap_form_widget_test_',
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
    WidgetTester tester, {
    String patientId = DemoFixtures.patient1Id,
    ThemeData? theme,
  }) async {
    final patient = await loadPatient(tester, patientId);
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

  String fieldText(WidgetTester tester, String key) {
    return tester
            .widget<TextField>(find.byKey(ValueKey<String>(key)))
            .controller
            ?.text ??
        '';
  }

  Future<void> tapSubmit(WidgetTester tester) async {
    final submit = find.byKey(const ValueKey<String>('soap-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  testWidgets('form SOAP tahap 1 tampil dengan label dan satuan', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    expect(
      find.byKey(const ValueKey<String>('soap-form-card')),
      findsOneWidget,
    );
    expect(find.text('S — Subjective'), findsOneWidget);
    expect(find.text('O — Objective'), findsOneWidget);
    expect(find.text('Keluhan utama *'), findsOneWidget);
    expect(find.text('Tekanan darah sistolik (mmHg)'), findsOneWidget);
    expect(find.text('Tekanan darah diastolik (mmHg)'), findsOneWidget);
    expect(find.text('Suhu tubuh (°C)'), findsOneWidget);
    expect(find.text('Berat badan (kg)'), findsOneWidget);
    expect(find.text('Denyut nadi (bpm)'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('soap-submit')),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('perawat dan bidan juga dapat mengisi S/O', (tester) async {
    for (final role in [UserRole.nurse, UserRole.midwife]) {
      await controller.switchToRole(role);
      await pumpExaminationPage(tester);
      expect(
        find.byKey(const ValueKey<String>('soap-form-card')),
        findsOneWidget,
      );
    }
  });

  testWidgets('keluhan wajib dan input lain tidak hilang saat gagal', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      '   ',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-systolic')),
      '120',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-temperature')),
      '36.5',
    );
    await tapSubmit(tester);

    expect(find.text('Keluhan utama wajib diisi'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('soap-validated-summary')),
      findsNothing,
    );
    expect(fieldText(tester, 'soap-systolic'), '120');
    expect(fieldText(tester, 'soap-temperature'), '36.5');
  });

  testWidgets('nilai non-numerik dan negatif ditolak tanpa menghapus input', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Demam tinggi',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-systolic')),
      '-120',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-pulse')),
      'abc',
    );
    await tapSubmit(tester);

    expect(find.text('Nilai tidak boleh negatif'), findsOneWidget);
    expect(find.text('Masukkan angka yang valid'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('soap-validated-summary')),
      findsNothing,
    );
    expect(fieldText(tester, 'soap-subjective'), 'Demam tinggi');
    expect(fieldText(tester, 'soap-systolic'), '-120');
    expect(fieldText(tester, 'soap-pulse'), 'abc');
  });

  testWidgets(
    'field opsional dapat kosong dan validasi menampilkan ringkasan',
    (tester) async {
      await controller.switchToRole(UserRole.doctor);
      await pumpExaminationPage(tester);

      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-subjective')),
        'Batuk kering',
      );
      await tapSubmit(tester);

      expect(
        find.byKey(const ValueKey<String>('soap-validated-summary')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('soap-summary-blood-pressure')),
            )
            .data,
        'Tekanan darah: Tidak diisi',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('soap-summary-pulse')),
            )
            .data,
        'Denyut nadi: Tidak diisi',
      );
    },
  );

  testWidgets('nilai ekstrem memerlukan konfirmasi dan tidak dikoreksi', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Kondisi berat',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-systolic')),
      '300',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-temperature')),
      '45',
    );
    await tapSubmit(tester);

    expect(
      find.byKey(const ValueKey<String>('soap-extreme-dialog')),
      findsOneWidget,
    );
    expect(find.text('Konfirmasi nilai ekstrem'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('soap-extreme-warning-systolic')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-extreme-warning-temperature')),
      findsOneWidget,
    );

    // Batal: input dan nilai tetap, belum ada ringkasan tervalidasi.
    await tester.tap(find.byKey(const ValueKey<String>('soap-extreme-cancel')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('soap-validated-summary')),
      findsNothing,
    );
    expect(fieldText(tester, 'soap-systolic'), '300');
    expect(fieldText(tester, 'soap-temperature'), '45');

    // Konfirmasi: nilai ekstrem diterima apa adanya.
    await tapSubmit(tester);
    await tester.tap(
      find.byKey(const ValueKey<String>('soap-extreme-confirm')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('soap-validated-summary')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('soap-summary-blood-pressure')),
          )
          .data,
      'Tekanan darah: 300/— mmHg',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('soap-summary-temperature')),
          )
          .data,
      'Suhu tubuh: 45 °C',
    );
  });

  testWidgets('form SOAP tidak overflow di layar kecil mode gelap', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester, theme: AppTheme.dark);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('soap-submit')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dokter melihat diagnosis cepat, resep, dan tanggal kontrol', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    expect(find.text('A — Assessment'), findsOneWidget);
    expect(find.text('P — Plan'), findsOneWidget);
    for (final diagnosis in [
      'ISPA',
      'Malaria',
      'TB',
      'Hipertensi',
      'Diabetes',
      'Diare',
      'Demam Berdarah',
    ]) {
      expect(
        find.byKey(ValueKey<String>('soap-quick-diagnosis-$diagnosis')),
        findsOneWidget,
      );
    }
    expect(
      find.byKey(const ValueKey<String>('soap-free-diagnosis')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-prescription-medicine-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-next-checkup-date')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-role-restricted')),
      findsNothing,
    );
  });

  testWidgets(
    'dokter dapat menyimpan diagnosis bebas, resep, dan tanggal kontrol',
    (tester) async {
      await controller.switchToRole(UserRole.doctor);
      await pumpExaminationPage(tester);

      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-subjective')),
        'Demam tiga hari',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('soap-free-diagnosis')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-free-diagnosis')),
        'Demam tifoid klinis',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-prescription-medicine-0')),
        'Paracetamol',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-prescription-dosage-0')),
        '500 mg 3x sehari',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-prescription-frequency-0')),
        '3',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-prescription-duration-0')),
        '5',
      );
      await tester.enterText(
        find.byKey(
          const ValueKey<String>('soap-prescription-reminder-times-0'),
        ),
        '08:00, 20:00',
      );
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowText =
          '${tomorrow.year.toString().padLeft(4, '0')}-'
          '${tomorrow.month.toString().padLeft(2, '0')}-'
          '${tomorrow.day.toString().padLeft(2, '0')}';
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-next-checkup-date')),
        tomorrowText,
      );
      await tapSubmit(tester);

      expect(
        find.byKey(const ValueKey<String>('soap-validated-summary')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('soap-summary-diagnosis')),
            )
            .data,
        'Diagnosis: Demam tifoid klinis',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('soap-summary-prescriptions')),
            )
            .data,
        'Resep: Paracetamol (500 mg 3x sehari, 3x/hari, 5 hari)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('soap-summary-next-checkup')),
            )
            .data,
        'Tanggal kontrol: $tomorrowText',
      );
    },
  );

  testWidgets('diagnosis cepat dapat dipilih dokter', (tester) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Batuk pilek',
    );
    final chip = find.byKey(
      const ValueKey<String>('soap-quick-diagnosis-ISPA'),
    );
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tapSubmit(tester);

    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('soap-summary-diagnosis')),
          )
          .data,
      'Diagnosis: ISPA',
    );
  });

  testWidgets('frekuensi dan durasi resep tidak positif ditolak', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Nyeri kepala',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-prescription-medicine-0')),
      'Paracetamol',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-prescription-dosage-0')),
      '500 mg',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-prescription-frequency-0')),
      '0',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-prescription-duration-0')),
      '-3',
    );
    await tapSubmit(tester);

    expect(find.text('Nilai harus lebih dari 0'), findsOneWidget);
    expect(find.text('Nilai tidak boleh negatif'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('soap-validated-summary')),
      findsNothing,
    );
    expect(fieldText(tester, 'soap-prescription-medicine-0'), 'Paracetamol');
  });

  testWidgets('tanggal kontrol lampau ditolak dan input tidak hilang', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpExaminationPage(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Kontrol rutin',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-next-checkup-date')),
      '2020-01-01',
    );
    await tapSubmit(tester);

    expect(
      find.text(
        'Tanggal kontrol tidak boleh lebih awal dari tanggal pemeriksaan',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-validated-summary')),
      findsNothing,
    );
    expect(fieldText(tester, 'soap-next-checkup-date'), '2020-01-01');
  });

  testWidgets('perawat dan bidan tidak dapat menulis A/P', (tester) async {
    for (final role in [UserRole.nurse, UserRole.midwife]) {
      await controller.switchToRole(role);
      await pumpExaminationPage(tester);

      expect(
        find.byKey(const ValueKey<String>('soap-subjective')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-quick-diagnosis-ISPA')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-free-diagnosis')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-prescription-medicine-0')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-next-checkup-date')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-role-restricted')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-subjective')),
        'Batuk',
      );
      await tapSubmit(tester);
      expect(
        find.byKey(const ValueKey<String>('soap-validated-summary')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-summary-diagnosis')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('soap-summary-prescriptions')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    }
  });
}
