import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/policy/role_policy.dart';
import 'package:istoriamed_tl/core/utils/demo_qr_payload.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/examination_repository.dart';
import 'package:istoriamed_tl/data/repositories/home_repository.dart';
import 'package:istoriamed_tl/data/repositories/istoria_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/reminder_scheduler.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/examination/mock_biometric_identifier.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedClock = DateTime(2026, 12, 17, 9, 0);

/// Regression suite fase 1: membuktikan alur utama pasien dan tenaga medis
/// beserta kriteria penerimaan global PRD berjalan end-to-end di SQLite lokal.
void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_phase1_regression_',
    );
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  AppDatabase openDatabase() => AppDatabase(
    factory: databaseFactoryFfi,
    path: dbPath,
    clock: () => _seedClock,
  );

  test('fresh install: seed demo, default pasien/Tetum, isolasi data, QR aman, '
      'dan mock biometrik', () async {
    final appDatabase = openDatabase();
    addTearDown(appDatabase.close);
    final db = await appDatabase.open();
    final users = UserRepository(appDatabase);

    final seedUsers = await users.findAll();
    expect(seedUsers, hasLength(4));
    for (final user in seedUsers) {
      expect(user.isDemo, isTrue);
      expect(user.fullName, contains('Demo'));
    }
    expect(seedUsers.where((u) => u.role == UserRole.admin), hasLength(1));
    expect(seedUsers.where((u) => u.role == UserRole.doctor), hasLength(1));
    expect(seedUsers.where((u) => u.role == UserRole.nurse), hasLength(1));
    expect(seedUsers.where((u) => u.role == UserRole.midwife), hasLength(1));
    expect(seedUsers.where((u) => u.role == UserRole.patient), isEmpty);
    expect(await db.query('medical_records'), isEmpty);
    expect(await db.query('prescriptions'), isEmpty);
    expect(await db.query('notifications'), isEmpty);

    // Fixture test membuat data pasien sendiri; seeder produksi tidak lagi
    // membuat pasien/medis fiktif.
    await DemoFixtures.seedLegacyDemoData(db, now: _seedClock);

    final activeController = ActiveAccountController(database: appDatabase);
    addTearDown(activeController.dispose);
    await activeController.load();
    expect(activeController.activeUserId, DemoFixtures.patient1Id);
    expect(activeController.role, UserRole.patient);

    final localeController = LocaleController(
      settingsRepository: AppSettingsRepository(appDatabase),
    );
    addTearDown(localeController.dispose);
    await localeController.load();
    expect(localeController.locale, const Locale('tet'));

    // Beranda hanya memuat data pasien aktif.
    final home = await HomeRepository(
      appDatabase,
      clock: () => _seedClock,
    ).loadSummaryForPatient(DemoFixtures.patient1Id);
    expect(home.medicationDoses, hasLength(4));
    expect(home.hasScheduledDosesToday, isTrue);
    expect(home.nextCheckup?.date, DateTime(2026, 12, 20));
    expect(home.nextCheckup?.facilityName, DemoFixtures.nurseFacility);

    // Istoria terbaru ke terlama dan tidak bocor ke pasien lain.
    final istoria = IstoriaRepository(appDatabase);
    final patient1Timeline = await istoria.loadTimelineForPatient(
      DemoFixtures.patient1Id,
    );
    expect(patient1Timeline.map((entry) => entry.record.id).toList(), <String>[
      DemoFixtures.record2Id,
      DemoFixtures.record1Id,
    ]);
    expect(
      patient1Timeline.every(
        (entry) => entry.record.patientId == DemoFixtures.patient1Id,
      ),
      isTrue,
    );
    expect(
      patient1Timeline.map((entry) => entry.record.examinerName),
      containsAll(<String>[DemoFixtures.doctorName, DemoFixtures.nurseName]),
    );
    expect(
      patient1Timeline.map((entry) => entry.record.facilityName),
      containsAll(<String>[
        DemoFixtures.doctorFacility,
        DemoFixtures.nurseFacility,
      ]),
    );

    final patient2Timeline = await istoria.loadTimelineForPatient(
      DemoFixtures.patient2Id,
    );
    expect(patient2Timeline.map((entry) => entry.record.id).toList(), <String>[
      DemoFixtures.record3Id,
    ]);
    expect(patient2Timeline.single.record.patientId, DemoFixtures.patient2Id);
    expect(
      patient1Timeline.any(
        (entry) => entry.record.id == DemoFixtures.record3Id,
      ),
      isFalse,
    );

    // Notifikasi hanya milik pasien terkait dan mencakup obat + kontrol.
    final notifications = await NotificationRepository(
      appDatabase,
    ).listByUser(DemoFixtures.patient1Id);
    expect(notifications, hasLength(18));
    expect(
      notifications.every((n) => n.userId == DemoFixtures.patient1Id),
      isTrue,
    );
    expect(notifications.map((n) => n.type).toSet(), <NotificationType>{
      NotificationType.medication,
      NotificationType.checkup,
    });
    expect(
      await NotificationRepository(
        appDatabase,
      ).listByUser(DemoFixtures.patient2Id),
      isEmpty,
    );

    // QR demo hanya identifier opaque tanpa PII/PHI.
    final patient1 = await users.requireById(DemoFixtures.patient1Id);
    final payload = DemoQrPayload.forUser(patient1);
    expect(payload, startsWith('${DemoQrPayload.prefix}:'));
    for (final forbidden in <String>[
      'Maria',
      'Costa',
      '1998-04-12',
      'Penicillin',
      DemoFixtures.patient1Id,
    ]) {
      expect(payload, isNot(contains(forbidden)));
    }

    // Mock biometrik hanya memetakan token dummy, bukan biometrik mentah.
    final identified = await const MockBiometricIdentifier()
        .identifyMappedDemoPatient(appDatabase);
    expect(identified?.id, DemoFixtures.patient1Id);
    expect(identified?.fingerprintToken, 'demo-fingerprint-patient-001');
    expect(
      await const MockBiometricIdentifier(
        demoToken: 'token-tidak-dikenal',
      ).identifyMappedDemoPatient(appDatabase),
      isNull,
    );

    // Pasien tidak memiliki capability mencari pasien lain.
    expect(
      RolePolicy.canAccessPatientData(
        patient1.role,
        activeUserId: patient1.id,
        targetPatientId: DemoFixtures.patient2Id,
      ),
      isFalse,
    );
  });

  test('force close/reopen: akun aktif, locale, status notifikasi, dan data '
      'tetap persisten tanpa seed ganda', () async {
    var appDatabase = openDatabase();
    var activeController = ActiveAccountController(database: appDatabase);
    final localeController = LocaleController(
      settingsRepository: AppSettingsRepository(appDatabase),
    );
    final db = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(db, now: _seedClock);
    await activeController.load();
    await localeController.load();

    final notificationRepository = NotificationRepository(
      appDatabase,
      clock: () => _seedClock,
    );
    final before = await notificationRepository.listByUser(
      DemoFixtures.patient1Id,
    );
    final pendingMedication = before.firstWhere(
      (n) => n.type == NotificationType.medication && !n.isCompleted,
    );
    await notificationRepository.markCompleted(pendingMedication.id);
    final completed = await notificationRepository.findById(
      pendingMedication.id,
    );
    expect(completed, isNotNull);
    expect(completed!.isCompleted, isTrue);
    expect(completed.completedAt, isNotNull);

    await localeController.setLocale(const Locale('pt'));
    await localeController.setLocale(const Locale('id'));
    expect(localeController.locale, const Locale('id'));

    localeController.dispose();
    activeController.dispose();
    await appDatabase.close();

    // Cold start / reopen database yang sama.
    appDatabase = openDatabase();
    addTearDown(appDatabase.close);
    activeController = ActiveAccountController(database: appDatabase);
    addTearDown(activeController.dispose);
    final restartedLocale = LocaleController(
      settingsRepository: AppSettingsRepository(appDatabase),
    );
    addTearDown(restartedLocale.dispose);
    await appDatabase.open();
    await activeController.load();
    await restartedLocale.load();

    expect(activeController.activeUserId, DemoFixtures.patient1Id);
    expect(activeController.role, UserRole.patient);
    expect(restartedLocale.locale, const Locale('id'));

    final reopenedDb = await appDatabase.open();
    expect(await reopenedDb.query('users'), hasLength(7));
    expect(await reopenedDb.query('medical_records'), hasLength(3));
    expect(await reopenedDb.query('prescriptions'), hasLength(2));
    expect(await reopenedDb.query('notifications'), hasLength(18));

    final after = await NotificationRepository(
      appDatabase,
    ).listByUser(DemoFixtures.patient1Id);
    expect(after, hasLength(before.length));
    final persisted = after.firstWhere((n) => n.id == pendingMedication.id);
    expect(persisted.isCompleted, isTrue);
    expect(persisted.completedAt, isNotNull);

    final added = await ReminderScheduler(
      appDatabase,
      clock: () => _seedClock,
    ).ensureScheduledForPatient(DemoFixtures.patient1Id);
    expect(added, 0, reason: 'Pembukaan ulang tidak boleh membuat duplikat');

    final timeline = await IstoriaRepository(
      appDatabase,
    ).loadTimelineForPatient(DemoFixtures.patient1Id);
    expect(timeline, hasLength(2));
  });

  test(
    'alur tenaga medis: role dummy, pencarian ambigu, pendaftaran tanpa '
    'telepon, simpan pemeriksaan atomik, audit immutable, dan batas A/P',
    () async {
      final appDatabase = openDatabase();
      addTearDown(appDatabase.close);
      final db = await appDatabase.open();
      await DemoFixtures.seedLegacyDemoData(db, now: _seedClock);

      final users = UserRepository(appDatabase);
      final controller = ActiveAccountController(database: appDatabase);
      addTearDown(controller.dispose);
      await controller.load();

      // Switch role mengganti akun dummy, bukan mengubah role pasien.
      await controller.switchToRole(UserRole.doctor);
      expect(controller.activeUserId, DemoFixtures.doctorId);
      expect(
        (await users.requireById(DemoFixtures.patient1Id)).role,
        UserRole.patient,
      );

      // Pencarian parsial case-insensitive + filter tahun lahir.
      final byName = await users.searchPatients(query: 'MAR');
      expect(byName.map((u) => u.id), <String>[DemoFixtures.patient1Id]);
      final byYear = await users.searchPatients(query: 'mar', birthYear: 1998);
      expect(byYear.map((u) => u.id), <String>[DemoFixtures.patient1Id]);
      expect(await users.searchPatients(query: 'rui'), isEmpty);

      // Duplikasi memberi peringatan tanpa auto-merge.
      final duplicates = await users.findPotentialDuplicates(
        fullName: 'Maria da Costa Demo',
        birthDate: DateTime(1998, 4, 12),
      );
      expect(duplicates.map((u) => u.id), contains(DemoFixtures.patient1Id));

      final duplicatePatient = await users.registerPatient(
        fullName: 'Maria da Costa Demo',
        birthDate: DateTime(1998, 4, 12),
      );
      expect(duplicatePatient.id, isNot(DemoFixtures.patient1Id));
      expect(duplicatePatient.role, UserRole.patient);
      expect(duplicatePatient.phone, isNull);
      expect(duplicatePatient.isDemo, isFalse);
      expect(
        await users.findPotentialDuplicates(
          fullName: 'Maria da Costa Demo',
          birthDate: DateTime(1998, 4, 12),
        ),
        hasLength(2),
      );
      expect(
        await users.findPatientById(DemoFixtures.patient1Id),
        isNotNull,
        reason: 'Pendaftaran duplikat tidak boleh menggabungkan/menghapus data',
      );

      final ambiguous = await users.searchPatients(query: 'maria');
      expect(ambiguous, hasLength(2));

      // Daftarkan pasien baru tanpa telepon.
      final newPatient = await users.registerPatient(
        fullName: 'Pasien Baru Regresi Demo',
        birthYear: 2000,
      );
      expect(newPatient.role, UserRole.patient);
      expect(newPatient.phone, isNull);
      expect(newPatient.birthYear, 2000);
      expect(
        (await users.searchPatients(
          query: 'pasien baru',
          birthYear: 2000,
        )).map((u) => u.id),
        contains(newPatient.id),
      );

      // Ringkasan pra-pemeriksaan memakai data pasien terpilih.
      final istoria = IstoriaRepository(appDatabase);
      expect(await istoria.loadTimelineForPatient(newPatient.id), isEmpty);
      final patient1History = await istoria.loadTimelineForPatient(
        DemoFixtures.patient1Id,
      );
      expect(patient1History, hasLength(2));

      final doctor = await users.requireById(DemoFixtures.doctorId);
      final examinationRepository = ExaminationRepository(
        appDatabase,
        clock: () => _seedClock,
      );
      final saved = await examinationRepository.saveExamination(
        id: 'record-regression-001',
        patient: newPatient,
        examiner: doctor,
        subjective: 'Demam dan batuk (demo regresi)',
        bloodPressureSystolic: 118,
        bloodPressureDiastolic: 78,
        temperature: 38.1,
        weight: 55.0,
        pulse: 90,
        assessmentDiagnosis: 'ISPA (demo)',
        treatmentPlan: 'Istirahat dan hidrasi (demo)',
        nextCheckupDate: DateTime(2026, 12, 24),
        prescriptions: const <ExaminationPrescriptionInput>[
          ExaminationPrescriptionInput(
            id: 'rx-regression-001',
            medicineName: 'Paracetamol (demo)',
            dosage: '500 mg',
            frequencyPerDay: 2,
            durationDays: 2,
            reminderTimes: <String>['08:00', '20:00'],
          ),
        ],
      );

      expect(saved.record.patientId, newPatient.id);
      expect(saved.record.examinerId, doctor.id);
      expect(saved.record.examinerName, doctor.fullName);
      expect(saved.record.examinerRole, UserRole.doctor);
      expect(saved.record.facilityName, doctor.facilityName);
      expect(saved.record.createdAt, _seedClock.toUtc());
      expect(saved.prescriptions, hasLength(1));
      expect(saved.notifications, hasLength(5));

      final records = MedicalRecordRepository(appDatabase);
      final storedRecord = await records.findById('record-regression-001');
      expect(storedRecord, isNotNull);
      expect(storedRecord!.examinerId, doctor.id);
      expect(storedRecord.facilityName, doctor.facilityName);

      final storedPrescriptions = await PrescriptionRepository(
        appDatabase,
      ).listByMedicalRecord('record-regression-001');
      expect(storedPrescriptions, hasLength(1));
      expect(storedPrescriptions.single.patientId, newPatient.id);
      expect(storedPrescriptions.single.reminderTimes, <String>[
        '08:00',
        '20:00',
      ]);

      final newPatientNotifications = await NotificationRepository(
        appDatabase,
      ).listByUser(newPatient.id);
      expect(newPatientNotifications, hasLength(5));
      expect(
        newPatientNotifications.where(
          (n) => n.type == NotificationType.checkup,
        ),
        hasLength(1),
      );
      expect(
        newPatientNotifications.where(
          (n) => n.type == NotificationType.medication,
        ),
        hasLength(4),
      );

      // Audit trail immutable: update/delete ditolak dan data tidak berubah.
      await expectLater(records.update(storedRecord), throwsUnsupportedError);
      await expectLater(
        records.updateAuditMetadata(storedRecord.id),
        throwsUnsupportedError,
      );
      await expectLater(
        records.deleteById(storedRecord.id),
        throwsUnsupportedError,
      );
      await expectLater(
        examinationRepository.rejectUpdate(),
        throwsUnsupportedError,
      );
      await expectLater(
        examinationRepository.rejectDelete(),
        throwsUnsupportedError,
      );
      final unchanged = await records.findById('record-regression-001');
      expect(unchanged, isNotNull);
      expect(unchanged!.examinerName, doctor.fullName);
      expect(unchanged.facilityName, doctor.facilityName);

      // Kegagalan insert resep me-rollback seluruh transaksi pemeriksaan.
      final notificationCountBefore = newPatientNotifications.length;
      await expectLater(
        examinationRepository.saveExamination(
          id: 'record-regression-rollback',
          patient: newPatient,
          examiner: doctor,
          subjective: 'Gagal simpan (demo)',
          nextCheckupDate: DateTime(2026, 12, 25),
          prescriptions: const <ExaminationPrescriptionInput>[
            ExaminationPrescriptionInput(
              // ID seed yang sudah ada memicu PK conflict.
              id: DemoFixtures.prescription1Id,
              medicineName: 'Duplikat (demo)',
              dosage: '1 tablet',
              frequencyPerDay: 1,
              durationDays: 1,
              reminderTimes: <String>['09:00'],
            ),
          ],
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect(await records.findById('record-regression-rollback'), isNull);
      expect(
        await NotificationRepository(appDatabase).listByUser(newPatient.id),
        hasLength(notificationCountBefore),
      );
      expect(
        await PrescriptionRepository(
          appDatabase,
        ).listByMedicalRecord('record-regression-rollback'),
        isEmpty,
      );

      // Perawat/bidan: S/O boleh, A/P/resep/kontrol ditolak.
      await controller.switchToRole(UserRole.nurse);
      expect(controller.activeUserId, DemoFixtures.nurseId);
      final nurse = await users.requireById(DemoFixtures.nurseId);
      final nurseSaved = await examinationRepository.saveExamination(
        id: 'record-regression-nurse',
        patient: newPatient,
        examiner: nurse,
        subjective: 'Kontrol tekanan darah (demo)',
        bloodPressureSystolic: 125,
        bloodPressureDiastolic: 82,
      );
      expect(nurseSaved.record.examinerRole, UserRole.nurse);
      expect(nurseSaved.record.assessmentDiagnosis, isNull);
      expect(nurseSaved.record.treatmentPlan, isNull);
      expect(nurseSaved.prescriptions, isEmpty);

      await expectLater(
        examinationRepository.saveExamination(
          patient: newPatient,
          examiner: nurse,
          subjective: 'Tidak boleh (demo)',
          assessmentDiagnosis: 'ISPA',
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        examinationRepository.saveExamination(
          patient: newPatient,
          examiner: nurse,
          subjective: 'Tidak boleh (demo)',
          treatmentPlan: 'Resep',
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        examinationRepository.saveExamination(
          patient: newPatient,
          examiner: nurse,
          subjective: 'Tidak boleh (demo)',
          nextCheckupDate: DateTime(2026, 12, 26),
        ),
        throwsA(isA<ArgumentError>()),
      );

      await controller.switchToRole(UserRole.midwife);
      expect(controller.activeUserId, DemoFixtures.midwifeId);
      expect(controller.role, UserRole.midwife);
      expect(controller.can(AppCapability.editSoapObjective), isTrue);
      expect(controller.can(AppCapability.editSoapAssessment), isFalse);
      expect(controller.can(AppCapability.prescribeMedication), isFalse);

      // Role akun seed asli tidak berubah oleh pergantian akun.
      expect(
        (await users.requireById(DemoFixtures.patient1Id)).role,
        UserRole.patient,
      );
      expect(
        (await users.requireById(DemoFixtures.doctorId)).role,
        UserRole.doctor,
      );
    },
  );
}
