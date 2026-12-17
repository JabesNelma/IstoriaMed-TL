import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/reminder_constants.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/prescription.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/reminder_scheduler.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedTime = DateTime(2026, 12, 17, 8, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late ReminderScheduler scheduler;
  late NotificationRepository notificationRepository;
  late PrescriptionRepository prescriptionRepository;
  late MedicalRecordRepository medicalRecordRepository;
  late UserRepository userRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_reminder_test_',
    );
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => _seedTime,
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    scheduler = ReminderScheduler(appDatabase, clock: () => _seedTime);
    notificationRepository = NotificationRepository(
      appDatabase,
      clock: () => _seedTime,
    );
    prescriptionRepository = PrescriptionRepository(appDatabase);
    medicalRecordRepository = MedicalRecordRepository(
      appDatabase,
      clock: () => _seedTime,
    );
    userRepository = UserRepository(appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('seed yang sudah lengkap tidak menghasilkan reminder duplikat', () async {
    final before = await notificationRepository.listByUser(
      DemoFixtures.patient1Id,
    );
    final inserted = await scheduler.ensureScheduledForPatient(
      DemoFixtures.patient1Id,
      now: _seedTime,
    );
    expect(inserted, 0);

    final after = await notificationRepository.listByUser(
      DemoFixtures.patient1Id,
    );
    expect(after, hasLength(before.length));

    final combos = after
        .map(
          (n) =>
              '${n.userId}|${n.prescriptionId}|${n.medicalRecordId}|'
              '${n.type.dbValue}|${n.scheduledTime.toUtc().toIso8601String()}',
        )
        .toList();
    expect(combos.toSet(), hasLength(combos.length));
  });

  test(
    'jadwal obat mengikuti reminder_times, durasi, dan horizon terdokumentasi',
    () async {
      const horizon = ReminderConstants.horizonDays;
      expect(horizon, 7);

      await prescriptionRepository.insert(
        Prescription(
          id: 'rx-horizon-demo',
          medicalRecordId: DemoFixtures.record3Id,
          patientId: DemoFixtures.patient2Id,
          medicineName: 'Obat Horizon (demo)',
          dosage: '1 tablet (demo)',
          frequencyPerDay: 2,
          durationDays: 30,
          reminderTimes: const <String>['06:30', '18:45'],
          startDate: DateTime(2026, 12, 17),
          createdAt: DateTime.utc(2026, 12, 17, 8, 0),
        ),
      );

      final inserted = await scheduler.ensureScheduledForPatient(
        DemoFixtures.patient2Id,
        now: _seedTime,
      );
      expect(inserted, horizon * 2);

      final notifications = await notificationRepository.listByUser(
        DemoFixtures.patient2Id,
      );
      expect(notifications, hasLength(horizon * 2));
      expect(
        notifications.every((n) => n.type == NotificationType.medication),
        isTrue,
      );
      expect(
        notifications.every((n) => n.userId == DemoFixtures.patient2Id),
        isTrue,
      );
      expect(
        notifications.every((n) => n.prescriptionId == 'rx-horizon-demo'),
        isTrue,
      );
      expect(
        notifications.map((n) => n.scheduledTime.toLocal().day).toSet(),
        <int>{17, 18, 19, 20, 21, 22, 23},
      );
      expect(
        notifications.map((n) => n.scheduledTime.toLocal().hour).toSet(),
        <int>{6, 18},
      );
      expect(
        notifications.map((n) => n.scheduledTime.toLocal().minute).toSet(),
        <int>{30, 45},
      );

      // Pembukaan ulang layar tidak membuat duplikat.
      final secondRun = await scheduler.ensureScheduledForPatient(
        DemoFixtures.patient2Id,
        now: _seedTime,
      );
      expect(secondRun, 0);
      expect(
        await notificationRepository.listByUser(DemoFixtures.patient2Id),
        hasLength(horizon * 2),
      );

      // Data pasien lain tidak ikut terpengaruh.
      final patient1 = await notificationRepository.listByUser(
        DemoFixtures.patient1Id,
      );
      expect(
        patient1.any((n) => n.prescriptionId == 'rx-horizon-demo'),
        isFalse,
      );
    },
  );

  test('resep tanpa reminder_times tidak membuat pengingat obat', () async {
    await prescriptionRepository.insert(
      Prescription(
        id: 'rx-no-times-demo',
        medicalRecordId: DemoFixtures.record3Id,
        patientId: DemoFixtures.patient2Id,
        medicineName: 'Tanpa Pengingat (demo)',
        dosage: '1 tablet',
        frequencyPerDay: 1,
        durationDays: 3,
        reminderTimes: null,
        startDate: DateTime(2026, 12, 17),
        createdAt: DateTime.utc(2026, 12, 17, 8, 0),
      ),
    );
    await prescriptionRepository.insert(
      Prescription(
        id: 'rx-empty-times-demo',
        medicalRecordId: DemoFixtures.record3Id,
        patientId: DemoFixtures.patient2Id,
        medicineName: 'Array Kosong (demo)',
        dosage: '1 tablet',
        frequencyPerDay: 1,
        durationDays: 3,
        reminderTimes: const <String>[],
        startDate: DateTime(2026, 12, 17),
        createdAt: DateTime.utc(2026, 12, 17, 8, 0),
      ),
    );

    final inserted = await scheduler.ensureScheduledForPatient(
      DemoFixtures.patient2Id,
      now: _seedTime,
    );
    expect(inserted, 0);
    expect(
      await notificationRepository.listByUser(DemoFixtures.patient2Id),
      isEmpty,
    );
  });

  test(
    'reminder kontrol terbentuk dari next_checkup_date tanpa duplikat',
    () async {
      final patient = await userRepository.requireById(DemoFixtures.patient3Id);
      final doctor = await userRepository.requireById(DemoFixtures.doctorId);
      await medicalRecordRepository.createExamination(
        id: 'record-checkup-demo',
        patient: patient,
        examiner: doctor,
        subjective: 'Kontrol lanjutan (demo)',
        nextCheckupDate: DateTime(2026, 12, 21),
        createdAt: DateTime.utc(2026, 12, 17, 8, 0),
      );

      final inserted = await scheduler.ensureScheduledForPatient(
        DemoFixtures.patient3Id,
        now: _seedTime,
      );
      expect(inserted, 1);

      final notifications = await notificationRepository.listByUser(
        DemoFixtures.patient3Id,
      );
      expect(notifications, hasLength(1));
      final checkup = notifications.single;
      expect(checkup.type, NotificationType.checkup);
      expect(checkup.userId, DemoFixtures.patient3Id);
      expect(checkup.medicalRecordId, 'record-checkup-demo');
      expect(checkup.prescriptionId, isNull);
      expect(checkup.isCompleted, isFalse);
      final scheduledLocal = checkup.scheduledTime.toLocal();
      expect(scheduledLocal, DateTime(2026, 12, 21, 9, 0));
      expect(checkup.body, contains(DemoFixtures.doctorFacility));
      expect(checkup.body, contains('21/12/2026'));

      final secondRun = await scheduler.ensureScheduledForPatient(
        DemoFixtures.patient3Id,
        now: _seedTime,
      );
      expect(secondRun, 0);
      expect(
        await notificationRepository.listByUser(DemoFixtures.patient3Id),
        hasLength(1),
      );
    },
  );

  test(
    'reminder lampau tidak auto-complete dan status selesai tidak direset',
    () async {
      final pending = await notificationRepository.listByUser(
        DemoFixtures.patient1Id,
        isCompleted: false,
      );
      final completedTarget = pending.lastWhere(
        (n) => n.type == NotificationType.medication,
      );
      await notificationRepository.markCompleted(completedTarget.id);

      // Jalankan ulang pada hari berikutnya: reminder lama tetap apa adanya.
      final later = _seedTime.add(const Duration(days: 1));
      final inserted = await scheduler.ensureScheduledForPatient(
        DemoFixtures.patient1Id,
        now: later,
      );
      expect(inserted, 0);

      final stored = await notificationRepository.findById(completedTarget.id);
      expect(stored!.isCompleted, isTrue);
      expect(stored.completedAt, isNotNull);

      final remainingIncomplete = await notificationRepository.listByUser(
        DemoFixtures.patient1Id,
        isCompleted: false,
      );
      final pastIncomplete = remainingIncomplete.where(
        (n) =>
            n.type == NotificationType.medication &&
            n.scheduledTime.toLocal().isBefore(_seedTime),
      );
      expect(pastIncomplete, isNotEmpty);
      expect(pastIncomplete.every((n) => !n.isCompleted), isTrue);
    },
  );

  test(
    'status selesai dan jadwal bertahan setelah database dibuka ulang',
    () async {
      final before = await notificationRepository.listByUser(
        DemoFixtures.patient1Id,
      );
      final target = before.firstWhere(
        (n) => n.type == NotificationType.medication && !n.isCompleted,
      );
      await notificationRepository.markCompleted(
        target.id,
        completedAt: DateTime.utc(2026, 12, 17, 8, 15),
      );

      await appDatabase.close();
      final reopened = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        clock: () => _seedTime,
      );
      addTearDown(reopened.close);
      await reopened.open();

      final reopenedRepo = NotificationRepository(
        reopened,
        clock: () => _seedTime,
      );
      final stored = await reopenedRepo.findById(target.id);
      expect(stored, isNotNull);
      expect(stored!.isCompleted, isTrue);
      expect(stored.completedAt, DateTime.utc(2026, 12, 17, 8, 15));

      final schedulerAgain = ReminderScheduler(
        reopened,
        clock: () => _seedTime,
      );
      expect(
        await schedulerAgain.ensureScheduledForPatient(DemoFixtures.patient1Id),
        0,
      );
      final after = await reopenedRepo.listByUser(DemoFixtures.patient1Id);
      expect(after, hasLength(before.length));
    },
  );

  test('semua reminder tetap milik patient yang diminta', () async {
    final notifications = await notificationRepository.listByUser(
      DemoFixtures.patient2Id,
    );
    expect(
      notifications.every((n) => n.userId == DemoFixtures.patient2Id),
      isTrue,
    );
    final patient1 = await notificationRepository.listByUser(
      DemoFixtures.patient1Id,
    );
    expect(patient1.every((n) => n.userId == DemoFixtures.patient1Id), isTrue);
  });
}
