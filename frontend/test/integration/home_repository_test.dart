import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/prescription.dart';
import 'package:istoriamed_tl/data/repositories/home_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedTime = DateTime(2026, 12, 17, 8, 0);
final _homeTime = DateTime(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late HomeRepository homeRepository;
  late NotificationRepository notificationRepository;
  late PrescriptionRepository prescriptionRepository;
  late MedicalRecordRepository medicalRecordRepository;
  late UserRepository userRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_home_test_');
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => _seedTime,
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    homeRepository = HomeRepository(appDatabase, clock: () => _homeTime);
    notificationRepository = NotificationRepository(
      appDatabase,
      clock: () => _homeTime,
    );
    prescriptionRepository = PrescriptionRepository(appDatabase);
    medicalRecordRepository = MedicalRecordRepository(
      appDatabase,
      clock: () => _homeTime,
    );
    userRepository = UserRepository(appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'ringkasan pasien aktif memuat jadwal obat terurut dan kontrol',
    () async {
      final summary = await homeRepository.loadSummaryForPatient(
        DemoFixtures.patient1Id,
      );

      expect(summary.hasScheduledDosesToday, isTrue);
      expect(
        summary.medicationDoses.map((d) => d.medicineName).toList(),
        <String>[
          'Paracetamol (demo)',
          'Amlodipine (demo)',
          'Paracetamol (demo)',
          'Paracetamol (demo)',
        ],
      );
      expect(
        summary.medicationDoses
            .map((d) => d.scheduledLocal.hour * 60 + d.scheduledLocal.minute)
            .toList(),
        <int>[7 * 60, 8 * 60, 13 * 60, 19 * 60],
      );
      expect(summary.medicationDoses.every((d) => d.dosage.isNotEmpty), isTrue);

      final checkup = summary.nextCheckup;
      expect(checkup, isNotNull);
      expect(checkup!.recordId, DemoFixtures.record2Id);
      expect(checkup.date, DateTime(2026, 12, 20));
      expect(checkup.facilityName, DemoFixtures.nurseFacility);
    },
  );

  test('reminder obat yang sudah selesai tidak masuk jadwal pending', () async {
    final todays = await notificationRepository.listByUserScheduledBetween(
      DemoFixtures.patient1Id,
      startUtc: DateTime(2026, 12, 17).toUtc(),
      endUtc: DateTime(2026, 12, 18).toUtc(),
    );
    final amlodipine = todays.singleWhere(
      (n) =>
          n.prescriptionId == DemoFixtures.prescription2Id &&
          n.type == NotificationType.medication &&
          n.scheduledTime.toLocal().hour == 8,
    );
    await notificationRepository.markCompleted(amlodipine.id);

    final summary = await homeRepository.loadSummaryForPatient(
      DemoFixtures.patient1Id,
    );
    expect(summary.hasScheduledDosesToday, isTrue);
    expect(
      summary.medicationDoses.map((d) => d.medicineName).toList(),
      <String>[
        'Paracetamol (demo)',
        'Paracetamol (demo)',
        'Paracetamol (demo)',
      ],
    );
    expect(
      summary.medicationDoses.every(
        (d) => d.scheduledLocal.hour != 8 || d.scheduledLocal.minute != 0,
      ),
      isTrue,
    );
  });

  test(
    'pasien tanpa resep aktif dan tanpa kontrol punya ringkasan kosong',
    () async {
      final patient3 = await homeRepository.loadSummaryForPatient(
        DemoFixtures.patient3Id,
      );
      expect(patient3.hasScheduledDosesToday, isFalse);
      expect(patient3.medicationDoses, isEmpty);
      expect(patient3.nextCheckup, isNull);

      // Data pasien lain tidak boleh bocor ke ringkasan pasien ini.
      final patient2 = await homeRepository.loadSummaryForPatient(
        DemoFixtures.patient2Id,
      );
      expect(patient2.medicationDoses, isEmpty);
      expect(patient2.nextCheckup, isNull);
      expect(
        patient2.medicationDoses.any(
          (d) => d.medicineName.contains('Paracetamol'),
        ),
        isFalse,
      );
    },
  );

  test(
    'resep hanya aktif pada rentang start_date sampai duration_days',
    () async {
      Future<void> addPrescription({
        required String id,
        required DateTime startDate,
        required int durationDays,
        List<String>? times,
      }) {
        return prescriptionRepository.insert(
          Prescription(
            id: id,
            medicalRecordId: DemoFixtures.record3Id,
            patientId: DemoFixtures.patient2Id,
            medicineName: 'Obat $id',
            dosage: '1 tablet',
            frequencyPerDay: 1,
            durationDays: durationDays,
            reminderTimes: times,
            startDate: startDate,
            createdAt: DateTime.utc(2026, 12, 16, 8, 0),
          ),
        );
      }

      await addPrescription(
        id: 'rx-past',
        startDate: DateTime(2026, 12, 16),
        durationDays: 1,
        times: const <String>['09:00'],
      );
      await addPrescription(
        id: 'rx-future',
        startDate: DateTime(2026, 12, 18),
        durationDays: 2,
        times: const <String>['10:00'],
      );
      await addPrescription(
        id: 'rx-active',
        startDate: DateTime(2026, 12, 17),
        durationDays: 1,
        times: const <String>['11:00'],
      );
      await addPrescription(
        id: 'rx-no-reminder',
        startDate: DateTime(2026, 12, 17),
        durationDays: 2,
        times: null,
      );

      final summary = await homeRepository.loadSummaryForPatient(
        DemoFixtures.patient2Id,
      );
      expect(
        summary.medicationDoses.map((d) => d.prescriptionId).toList(),
        <String>['rx-active'],
      );
      expect(summary.hasScheduledDosesToday, isTrue);
    },
  );

  test(
    'jadwal kontrol memilih tanggal terdekat dan mengabaikan tanggal lampau',
    () async {
      final patient = await userRepository.requireById(DemoFixtures.patient3Id);
      final doctor = await userRepository.requireById(DemoFixtures.doctorId);

      await medicalRecordRepository.createExamination(
        id: 'record-past-checkup',
        patient: patient,
        examiner: doctor,
        subjective: 'Kontrol lampau (demo)',
        nextCheckupDate: DateTime(2026, 12, 16),
        createdAt: DateTime.utc(2026, 12, 15, 8, 0),
      );
      await medicalRecordRepository.createExamination(
        id: 'record-far-checkup',
        patient: patient,
        examiner: doctor,
        subjective: 'Kontrol jauh (demo)',
        nextCheckupDate: DateTime(2026, 12, 25),
        createdAt: DateTime.utc(2026, 12, 16, 8, 0),
      );
      await medicalRecordRepository.createExamination(
        id: 'record-near-checkup',
        patient: patient,
        examiner: doctor,
        subjective: 'Kontrol dekat (demo)',
        nextCheckupDate: DateTime(2026, 12, 18),
        createdAt: DateTime.utc(2026, 12, 17, 8, 0),
      );

      final summary = await homeRepository.loadSummaryForPatient(
        DemoFixtures.patient3Id,
      );
      expect(summary.nextCheckup, isNotNull);
      expect(summary.nextCheckup!.recordId, 'record-near-checkup');
      expect(summary.nextCheckup!.date, DateTime(2026, 12, 18));
      expect(summary.nextCheckup!.facilityName, DemoFixtures.doctorFacility);
    },
  );

  test(
    'query notifikasi rentang hari hanya mengembalikan milik pengguna',
    () async {
      final todays = await notificationRepository.listByUserScheduledBetween(
        DemoFixtures.patient1Id,
        startUtc: DateTime(2026, 12, 17).toUtc(),
        endUtc: DateTime(2026, 12, 18).toUtc(),
      );
      expect(todays, isNotEmpty);
      expect(todays.every((n) => n.userId == DemoFixtures.patient1Id), isTrue);
      expect(todays.every((n) => !n.isCompleted), isTrue);

      final otherPatient = await notificationRepository
          .listByUserScheduledBetween(
            DemoFixtures.patient2Id,
            startUtc: DateTime(2026, 12, 17).toUtc(),
            endUtc: DateTime(2026, 12, 18).toUtc(),
          );
      expect(
        otherPatient.where((n) => n.type == NotificationType.medication),
        isEmpty,
      );
    },
  );
}
