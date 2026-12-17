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
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/istoria/istoria_labels.dart';
import 'package:istoriamed_tl/features/istoria/istoria_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_istoria_widget_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 8, 0),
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

  Future<void> pumpIstoria(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: theme ?? AppTheme.light,
          home: Scaffold(body: IstoriaPage()),
        ),
      ),
    );
    await settleAsync(tester);
  }

  testWidgets(
    'timeline menampilkan pemeriksaan akun aktif dari terbaru ke terlama',
    (tester) async {
      await pumpIstoria(tester);

      expect(find.text('Istoria Pribadi'), findsOneWidget);
      expect(find.text('2 pemeriksaan • terbaru ke terlama'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('istoria-timeline')),
        findsOneWidget,
      );

      final newest = find.byKey(
        const ValueKey<String>('istoria-item-${DemoFixtures.record2Id}'),
      );
      final older = find.byKey(
        const ValueKey<String>('istoria-item-${DemoFixtures.record1Id}'),
      );
      expect(newest, findsOneWidget);
      expect(older, findsOneWidget);
      expect(
        tester.getTopLeft(newest).dy,
        lessThan(tester.getTopLeft(older).dy),
      );

      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>(
                  'istoria-item-date-${DemoFixtures.record2Id}',
                ),
              ),
            )
            .data,
        IstoriaLabels.dateTime(
          lookupAppLocalizations(const Locale('id')),
          DateTime.parse(DemoFixtures.record2CreatedAt),
        ),
      );
      expect(
        find.descendant(
          of: newest,
          matching: find.textContaining('Amlodipine (demo)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: newest,
          matching: find.textContaining('Nurse Isabel Guterres Demo'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: older,
          matching: find.textContaining('Paracetamol (demo)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: older,
          matching: find.textContaining('Dr. Rui Martins Demo'),
        ),
        findsOneWidget,
      );

      // Data pasien lain tidak boleh tampil.
      expect(find.textContaining('Malaria'), findsNothing);
      expect(find.textContaining('Domingos'), findsNothing);
      expect(
        find.byKey(
          const ValueKey<String>('istoria-item-${DemoFixtures.record3Id}'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'detail menampilkan SOAP read-only, obat, pemeriksa, fasilitas, tanggal',
    (tester) async {
      await pumpIstoria(tester);

      await tester.tap(
        find.byKey(
          const ValueKey<String>('istoria-item-${DemoFixtures.record2Id}'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Detail Pemeriksaan'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-examiner')),
            )
            .data,
        '${DemoFixtures.nurseName} (Perawat)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-facility')),
            )
            .data,
        DemoFixtures.nurseFacility,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-date')),
            )
            .data,
        IstoriaLabels.dateTime(
          lookupAppLocalizations(const Locale('id')),
          DateTime.parse(DemoFixtures.record2CreatedAt),
        ),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-subjective')),
            )
            .data,
        'Kontrol dan pemantauan tekanan darah (demo)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('istoria-detail-vital-systolic'),
              ),
            )
            .data,
        '130 mmHg',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('istoria-detail-vital-temperature'),
              ),
            )
            .data,
        '36.7 °C',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-diagnosis')),
            )
            .data,
        'Hipertensi (riwayat demo)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-plan')),
            )
            .data,
        'Lanjutkan pemantauan (demo)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('istoria-detail-next-checkup')),
            )
            .data,
        '20 Desember 2026',
      );
      expect(find.text('Amlodipine (demo)'), findsOneWidget);
      expect(find.text('Dosis/aturan pakai: Sesuai instruksi demo'), findsOne);
      expect(find.text('Frekuensi: 1 kali per hari'), findsOneWidget);
      expect(find.text('Durasi: 7 hari'), findsOneWidget);
      expect(find.text('Waktu pengingat: 08:00'), findsOneWidget);

      // Tidak ada kontrol ubah/hapus pada detail read-only.
      expect(find.byIcon(Icons.edit), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.textContaining('read-only'), findsOneWidget);

      // Kembali ke timeline.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Istoria Pribadi'), findsOneWidget);
    },
  );

  testWidgets('field kosong ditampilkan sebagai Tidak dicatat', (tester) async {
    final userRepository = UserRepository(appDatabase);
    final patient = await userRepository.requireById(DemoFixtures.patient3Id);
    final doctor = await userRepository.requireById(DemoFixtures.doctorId);
    await MedicalRecordRepository(
      appDatabase,
      clock: () => DateTime.utc(2026, 12, 17, 9, 0),
    ).createExamination(
      id: 'record-minimal',
      patient: patient,
      examiner: doctor,
      subjective: 'Hanya keluhan utama (demo)',
      createdAt: DateTime.utc(2026, 12, 17, 9, 0),
    );

    await controller.setActiveUser(DemoFixtures.patient3Id);
    await pumpIstoria(tester);

    await tester.tap(
      find.byKey(const ValueKey<String>('istoria-item-record-minimal')),
    );
    await tester.pumpAndSettle();

    for (final key in <String>[
      'istoria-detail-vital-systolic',
      'istoria-detail-vital-diastolic',
      'istoria-detail-vital-temperature',
      'istoria-detail-vital-weight',
      'istoria-detail-vital-pulse',
      'istoria-detail-diagnosis',
      'istoria-detail-plan',
      'istoria-detail-next-checkup',
    ]) {
      expect(
        tester.widget<Text>(find.byKey(ValueKey<String>(key))).data,
        'Tidak dicatat',
        reason: 'Field $key seharusnya Tidak dicatat',
      );
    }
    expect(
      tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('istoria-detail-prescriptions-empty'),
            ),
          )
          .data,
      'Tidak dicatat',
    );
    expect(
      find.byKey(const ValueKey<String>('istoria-detail-prescriptions')),
      findsNothing,
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('istoria-detail-examiner')),
          )
          .data,
      '${DemoFixtures.doctorName} (Dokter)',
    );
  });

  testWidgets('pergantian akun aktif memuat ulang timeline tanpa bocor', (
    tester,
  ) async {
    await pumpIstoria(tester);
    expect(find.textContaining('Paracetamol'), findsOneWidget);

    await tester.runAsync(
      () => controller.setActiveUser(DemoFixtures.patient2Id),
    );
    await settleAsync(tester);

    expect(find.textContaining('Paracetamol'), findsNothing);
    expect(find.textContaining('Amlodipine'), findsNothing);
    expect(
      find.byKey(
        const ValueKey<String>('istoria-item-${DemoFixtures.record3Id}'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Malaria'), findsOneWidget);

    await tester.runAsync(
      () => controller.setActiveUser(DemoFixtures.patient3Id),
    );
    await settleAsync(tester);
    expect(find.text('Belum ada riwayat pemeriksaan'), findsOneWidget);
    expect(find.textContaining('Malaria'), findsNothing);
  });

  testWidgets('akun medis melihat istoria pribadinya yang kosong', (
    tester,
  ) async {
    await controller.setActiveUser(DemoFixtures.doctorId);
    await pumpIstoria(tester);

    expect(find.text('Belum ada riwayat pemeriksaan'), findsOneWidget);
    expect(find.textContaining('Maria da Costa'), findsNothing);
    expect(find.textContaining('Malaria'), findsNothing);
  });

  testWidgets('IstoriaPage menampilkan empty state tanpa akun aktif', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        theme: AppTheme.light,
        home: const Scaffold(body: IstoriaPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Istoria'), findsOneWidget);
    expect(find.textContaining('Akun aktif belum dimuat'), findsOneWidget);
  });

  testWidgets('timeline dan detail tidak overflow di layar kecil', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await pumpIstoria(tester, theme: theme);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.byKey(
          const ValueKey<String>('istoria-item-${DemoFixtures.record2Id}'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byKey(const ValueKey<String>('istoria-detail-scroll')),
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
