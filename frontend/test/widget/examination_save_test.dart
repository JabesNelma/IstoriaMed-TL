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
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/examination/patient_examination_page.dart';
import 'package:istoriamed_tl/features/examination/soap_form_labels.dart';
import 'package:istoriamed_tl/features/examination/widgets/soap_subjective_objective_form.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_save_exam_widget_test_',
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
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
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

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await waitForDb(tester);
  }

  testWidgets(
    'dokter menyimpan pemeriksaan dengan audit, resep, dan notifikasi',
    (tester) async {
      await controller.switchToRole(UserRole.doctor);
      final patient = await loadPatient(tester, DemoFixtures.patient1Id);
      await pumpExaminationPage(tester, patient);

      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-subjective')),
        'Demam tiga hari',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-systolic')),
        '120',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-temperature')),
        '38.5',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('soap-free-diagnosis')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-free-diagnosis')),
        'Demam tifoid klinis',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('soap-plan-note')),
        'Istirahat dan banyak minum',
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

      await tapKey(tester, 'soap-submit');
      expect(
        find.byKey(const ValueKey<String>('soap-validated-summary')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('soap-save')), findsOneWidget);

      await tapKey(tester, 'soap-save');
      expect(
        find.byKey(const ValueKey<String>('soap-save-success')),
        findsOneWidget,
      );
      expect(
        find.text(
          SoapFormLabels(
            lookupAppLocalizations(const Locale('id')),
          ).saveSuccess,
        ),
        findsOneWidget,
      );

      final stored = await tester.runAsync(() async {
        final doctor = await UserRepository(
          appDatabase,
        ).requireById(DemoFixtures.doctorId);
        final records = await MedicalRecordRepository(
          appDatabase,
        ).listByPatient(patient.id);
        final record = records.firstWhere(
          (r) => r.subjective.contains('Demam tiga hari'),
        );
        final prescriptions = await PrescriptionRepository(
          appDatabase,
        ).listByMedicalRecord(record.id);
        final notifications = await NotificationRepository(
          appDatabase,
        ).listByUser(patient.id);
        return (
          doctor: doctor,
          record: record,
          prescriptions: prescriptions,
          notifications: notifications,
        );
      });
      final result = stored!;
      expect(result.record.examinerId, result.doctor.id);
      expect(result.record.examinerName, result.doctor.fullName);
      expect(result.record.examinerRole, UserRole.doctor);
      expect(result.record.facilityName, result.doctor.facilityName);
      expect(result.record.bloodPressureSystolic, 120);
      expect(result.record.temperature, 38.5);
      expect(result.record.assessmentDiagnosis, 'Demam tifoid klinis');
      expect(result.record.treatmentPlan, 'Istirahat dan banyak minum');

      expect(result.prescriptions, hasLength(1));
      final prescription = result.prescriptions.single;
      expect(prescription.medicalRecordId, result.record.id);
      expect(prescription.patientId, patient.id);
      expect(prescription.medicineName, 'Paracetamol');
      expect(prescription.dosage, '500 mg 3x sehari');
      expect(prescription.frequencyPerDay, 3);
      expect(prescription.durationDays, 5);
      expect(prescription.reminderTimes, <String>['08:00', '20:00']);

      final recordNotifications = result.notifications
          .where((n) => n.medicalRecordId == result.record.id)
          .toList();
      final checkup = recordNotifications.singleWhere(
        (n) => n.type == NotificationType.checkup,
      );
      expect(checkup.medicalRecordId, result.record.id);
      expect(checkup.userId, patient.id);
      final medication = recordNotifications
          .where((n) => n.type == NotificationType.medication)
          .toList();
      expect(medication, isNotEmpty);
      expect(
        medication.every((n) => n.prescriptionId == prescription.id),
        isTrue,
      );

      // Riwayat pra-pemeriksaan dimuat ulang setelah simpan.
      expect(
        find.byKey(ValueKey<String>('pre-exam-history-${result.record.id}')),
        findsOneWidget,
      );
      // Tidak ada kontrol edit/hapus pemeriksaan.
      expect(find.text('Edit pemeriksaan'), findsNothing);
      expect(find.text('Hapus pemeriksaan'), findsNothing);
    },
  );

  testWidgets('perawat menyimpan S/O tanpa A/P dan tanpa resep', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.nurse);
    final patient = await loadPatient(tester, DemoFixtures.patient2Id);
    await pumpExaminationPage(tester, patient);

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Kontrol tekanan darah',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-systolic')),
      '130',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-diastolic')),
      '85',
    );

    await tapKey(tester, 'soap-submit');
    expect(find.byKey(const ValueKey<String>('soap-save')), findsOneWidget);
    await tapKey(tester, 'soap-save');
    expect(
      find.byKey(const ValueKey<String>('soap-save-success')),
      findsOneWidget,
    );

    final stored = await tester.runAsync(() async {
      final nurse = await UserRepository(
        appDatabase,
      ).requireById(DemoFixtures.nurseId);
      final records = await MedicalRecordRepository(
        appDatabase,
      ).listByPatient(patient.id);
      final record = records.firstWhere(
        (r) => r.subjective == 'Kontrol tekanan darah',
      );
      final prescriptions = await PrescriptionRepository(
        appDatabase,
      ).listByMedicalRecord(record.id);
      final notifications = await NotificationRepository(
        appDatabase,
      ).listByUser(patient.id);
      return (
        nurse: nurse,
        record: record,
        prescriptions: prescriptions,
        notifications: notifications,
      );
    });
    final result = stored!;
    expect(result.record.examinerId, result.nurse.id);
    expect(result.record.examinerName, result.nurse.fullName);
    expect(result.record.examinerRole, UserRole.nurse);
    expect(result.record.assessmentDiagnosis, isNull);
    expect(result.record.treatmentPlan, isNull);
    expect(result.prescriptions, isEmpty);
    expect(
      result.notifications.where((n) => n.medicalRecordId == result.record.id),
      isEmpty,
    );
  });

  testWidgets('kegagalan simpan menampilkan error dan mempertahankan input', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 2400);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SoapSubjectiveObjectiveForm(
              role: UserRole.doctor,
              onSave: (_) async => throw StateError('gagal simulasi'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Keluhan uji gagal',
    );
    await tapKey(tester, 'soap-submit');
    await tapKey(tester, 'soap-save');

    expect(
      find.byKey(const ValueKey<String>('soap-save-error')),
      findsOneWidget,
    );
    expect(
      find.text(
        SoapFormLabels(lookupAppLocalizations(const Locale('id'))).saveError,
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-save-success')),
      findsNothing,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('soap-subjective')),
          )
          .controller
          ?.text,
      'Keluhan uji gagal',
    );
  });
}
