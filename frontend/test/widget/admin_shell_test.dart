import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/doctor_schedule_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/medicine_stock_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController accountController;

  final fixedNow = DateTime(2026, 12, 17, 9, 0);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_admin_widget_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => fixedNow,
    );
    await appDatabase.open();
    accountController = ActiveAccountController(database: appDatabase);
    await accountController.load();
  });

  tearDown(() async {
    accountController.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: accountController,
        localeController: LocaleController(initialLocale: const Locale('id')),
        showRoleSelectionOnStart: false,
        clock: () => fixedNow,
      ),
    );
    await settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> openAdminTab(WidgetTester tester, String label) async {
    final destination = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
    await tester.tap(destination);
    await settle(tester);
  }

  testWidgets('shell admin lima tab tanpa tombol + pemeriksaan SOAP', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(accountController.role, UserRole.admin);
    expect(
      find.byKey(const ValueKey<String>('admin-overview-page')),
      findsOneWidget,
    );
    final destinations = tester
        .widgetList<NavigationDestination>(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byType(NavigationDestination),
          ),
        )
        .map((d) => d.label)
        .toList();
    expect(destinations, <String>[
      'Operasional',
      'Konsultasi Hari Ini',
      'Stok Obat',
      'Jadwal Dokter',
      'Profil',
    ]);
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsNothing,
    );
    expect(find.byIcon(Icons.add), findsNothing);

    // Profil admin menampilkan badge role admin.
    await openAdminTab(tester, 'Profil');
    expect(
      find.byKey(const ValueKey<String>('profile-role-badge-admin')),
      findsOneWidget,
    );
    expect(find.text('Admin Rumah Sakit'), findsWidgets);
  });

  testWidgets('admin mendaftarkan pasien baru dari halaman operasional', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapKey(tester, 'admin-register-patient-button');

    expect(
      find.byKey(const ValueKey<String>('patient-registration-form')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('patient-registration-birth-year')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-registration-name')),
      'Pasien Baru Admin Demo',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-registration-birth-date')),
      '1991-07-08',
    );
    await tapKey(tester, 'patient-registration-save');

    expect(
      find.byKey(const ValueKey<String>('patient-registration-success-dialog')),
      findsOneWidget,
    );
    await tapKey(tester, 'patient-registration-success-ok');

    expect(
      find.byKey(const ValueKey<String>('admin-overview-page')),
      findsOneWidget,
    );
    expect(accountController.role, UserRole.admin);
    expect(accountController.activeUserId, DemoSeedData.adminId);

    final stored = await tester.runAsync(
      () => UserRepository(
        appDatabase,
      ).searchPatients(query: 'pasien baru admin'),
    );
    expect(stored, hasLength(1));
    expect(stored!.single.role, UserRole.patient);
    expect(stored.single.birthYear, 1991);
    expect(stored.single.phone, isNull);

    // Pasien hasil input admin dapat dipilih sebagai role pasien.
    final session = ActiveAccountController(database: appDatabase);
    addTearDown(session.dispose);
    await tester.runAsync(session.load);
    await tester.runAsync(() => session.switchToRole(UserRole.patient));
    expect(session.activeUserId, stored.single.id);
    expect(session.role, UserRole.patient);
  });

  testWidgets('admin mengelola stok obat dan melihat indikator stok menipis', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAdminTab(tester, 'Stok Obat');
    expect(
      find.byKey(const ValueKey<String>('admin-stock-page')),
      findsOneWidget,
    );
    expect(find.text('Belum ada stok obat'), findsOneWidget);

    await tapKey(tester, 'admin-stock-add-button');
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-stock-name')),
      'Paracetamol',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-stock-quantity')),
      '5',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-stock-unit')),
      'tablet',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-stock-minimum')),
      '10',
    );
    await tapKey(tester, 'admin-stock-form-save');

    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('5 tablet'), findsOneWidget);
    expect(find.text('Stok menipis'), findsOneWidget);

    final stocks = await tester.runAsync(
      () => MedicineStockRepository(appDatabase).listAll(),
    );
    expect(stocks, hasLength(1));
    final stockId = stocks!.single.id;

    await tapKey(tester, 'admin-stock-increase-$stockId');
    expect(find.text('6 tablet'), findsOneWidget);

    await tapKey(tester, 'admin-stock-decrease-$stockId');
    expect(find.text('5 tablet'), findsOneWidget);

    await tapKey(tester, 'admin-stock-edit-$stockId');
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-stock-minimum')),
      '2',
    );
    await tapKey(tester, 'admin-stock-form-save');
    expect(find.text('Stok aman'), findsOneWidget);
    expect(find.text('Stok menipis'), findsNothing);

    await tapKey(tester, 'admin-stock-delete-$stockId');
    expect(
      find.byKey(const ValueKey<String>('admin-stock-delete-dialog')),
      findsOneWidget,
    );
    await tapKey(tester, 'admin-stock-delete-confirm');
    expect(find.text('Belum ada stok obat'), findsOneWidget);
    expect(
      await tester.runAsync(
        () => MedicineStockRepository(appDatabase).listAll(),
      ),
      isEmpty,
    );
  });

  testWidgets('admin mengatur jadwal dokter, filter jam, dan kehadiran', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAdminTab(tester, 'Jadwal Dokter');
    expect(
      find.byKey(const ValueKey<String>('admin-schedules-page')),
      findsOneWidget,
    );
    expect(find.text('Belum ada jadwal dokter'), findsOneWidget);

    await tapKey(tester, 'admin-schedules-add-button');
    expect(
      find.byKey(const ValueKey<String>('admin-schedule-dialog')),
      findsOneWidget,
    );
    await tapKey(tester, 'admin-schedule-form-save');

    expect(find.text(DemoSeedData.doctorName), findsOneWidget);
    expect(find.text('08:00–16:00'), findsOneWidget);
    expect(find.text('Hadir'), findsWidgets);

    final schedules = await tester.runAsync(
      () => DoctorScheduleRepository(appDatabase).listByDate(fixedNow),
    );
    expect(schedules, hasLength(1));
    final scheduleId = schedules!.single.id;

    // Tambah jadwal di luar jam filter (09:00) tidak tampil di daftar.
    await tapKey(tester, 'admin-schedules-add-button');
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-schedule-start-time')),
      '18:00',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('admin-schedule-end-time')),
      '20:00',
    );
    await tapKey(tester, 'admin-schedule-form-save');
    expect(
      await tester.runAsync(
        () => DoctorScheduleRepository(appDatabase).listByDate(fixedNow),
      ),
      hasLength(2),
    );
    expect(
      find.byKey(ValueKey<String>('admin-schedule-item-$scheduleId')),
      findsOneWidget,
    );
    expect(find.text('18:00–20:00'), findsNothing);

    await tapKey(tester, 'admin-schedule-attendance-$scheduleId');
    expect(find.text('Tidak hadir / absen'), findsOneWidget);
    final updated = await tester.runAsync(
      () => DoctorScheduleRepository(appDatabase).findById(scheduleId),
    );
    expect(updated!.isPresent, isFalse);

    await tapKey(tester, 'admin-schedule-delete-$scheduleId');
    await tapKey(tester, 'admin-schedule-delete-confirm');
    expect(find.text('Belum ada jadwal dokter'), findsOneWidget);
  });

  testWidgets('konsultasi hari ini read-only untuk admin', (tester) async {
    late String recordId;
    await tester.runAsync(() async {
      final users = UserRepository(appDatabase, clock: () => fixedNow);
      final patient = await users.registerPatient(
        fullName: 'Pasien Konsultasi Admin',
        birthDate: DateTime(1990, 2, 2),
      );
      final doctor = await users.requireById(DemoSeedData.doctorId);
      final record =
          await MedicalRecordRepository(
            appDatabase,
            clock: () => fixedNow,
          ).createExamination(
            patient: patient,
            examiner: doctor,
            subjective: 'Demam dan batuk (demo admin)',
            assessmentDiagnosis: 'ISPA (demo)',
            createdAt: fixedNow.toUtc(),
          );
      recordId = record.id;
    });

    await pumpApp(tester);
    await openAdminTab(tester, 'Konsultasi Hari Ini');

    expect(
      find.byKey(const ValueKey<String>('admin-consultations-page')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('admin-consultation-item-$recordId')),
      findsOneWidget,
    );
    expect(find.text('Pasien Konsultasi Admin'), findsWidgets);
    expect(find.text(DemoSeedData.doctorName), findsNothing);
    expect(find.textContaining(DemoSeedData.doctorName), findsOneWidget);
    expect(find.text('Demam dan batuk (demo admin)'), findsOneWidget);
    expect(find.text('ISPA (demo)'), findsOneWidget);
    expect(find.text(DemoSeedData.doctorFacility), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('konsultasi hari ini menampilkan empty state', (tester) async {
    await pumpApp(tester);
    await openAdminTab(tester, 'Konsultasi Hari Ini');
    expect(find.text('Belum ada konsultasi hari ini'), findsOneWidget);
  });
}
