import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/prescription.dart';
import 'package:istoriamed_tl/data/repositories/istoria_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedTime = DateTime(2026, 12, 17, 8, 0);
final _checkTime = DateTime(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late IstoriaRepository istoriaRepository;
  late MedicalRecordRepository medicalRecordRepository;
  late PrescriptionRepository prescriptionRepository;
  late UserRepository userRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_istoria_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => _seedTime,
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    istoriaRepository = IstoriaRepository(appDatabase);
    medicalRecordRepository = MedicalRecordRepository(
      appDatabase,
      clock: () => _checkTime,
    );
    prescriptionRepository = PrescriptionRepository(appDatabase);
    userRepository = UserRepository(appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'timeline pasien aktif memuat data sendiri terbaru ke terlama',
    () async {
      final timeline = await istoriaRepository.loadTimelineForPatient(
        DemoFixtures.patient1Id,
      );

      expect(timeline.map((entry) => entry.record.id).toList(), <String>[
        DemoFixtures.record2Id,
        DemoFixtures.record1Id,
      ]);
      expect(
        timeline.every(
          (entry) => entry.record.patientId == DemoFixtures.patient1Id,
        ),
        isTrue,
      );
      expect(timeline[0].record.examinerName, DemoFixtures.nurseName);
      expect(timeline[0].record.examinerRole, UserRole.nurse);
      expect(timeline[0].record.facilityName, DemoFixtures.nurseFacility);
      expect(
        timeline[0].prescriptions.map((item) => item.id).toList(),
        <String>[DemoFixtures.prescription2Id],
      );
      expect(
        timeline[1].prescriptions.map((item) => item.id).toList(),
        <String>[DemoFixtures.prescription1Id],
      );

      // Data pasien lain tidak boleh ikut masuk timeline.
      expect(
        timeline.any((entry) => entry.record.id == DemoFixtures.record3Id),
        isFalse,
      );
      expect(
        timeline.any(
          (entry) =>
              entry.record.assessmentDiagnosis?.contains('Malaria') ?? false,
        ),
        isFalse,
      );
    },
  );

  test('pasien lain hanya melihat pemeriksaannya sendiri', () async {
    final patient2 = await istoriaRepository.loadTimelineForPatient(
      DemoFixtures.patient2Id,
    );
    expect(patient2.map((entry) => entry.record.id).toList(), <String>[
      DemoFixtures.record3Id,
    ]);
    expect(patient2.single.record.assessmentDiagnosis, contains('Malaria'));
    expect(patient2.single.prescriptions, isEmpty);

    final patient3 = await istoriaRepository.loadTimelineForPatient(
      DemoFixtures.patient3Id,
    );
    expect(patient3, isEmpty);

    final doctor = await istoriaRepository.loadTimelineForPatient(
      DemoFixtures.doctorId,
    );
    expect(doctor, isEmpty);
  });

  test(
    'pemeriksaan baru muncul paling atas dan metadata tetap snapshot',
    () async {
      final patient = await userRepository.requireById(DemoFixtures.patient3Id);
      final midwife = await userRepository.requireById(DemoFixtures.midwifeId);

      await medicalRecordRepository.createExamination(
        id: 'record-newest',
        patient: patient,
        examiner: midwife,
        subjective: 'Keluhan terbaru (demo)',
        createdAt: DateTime.utc(2026, 12, 17, 7, 30),
      );
      await medicalRecordRepository.createExamination(
        id: 'record-older',
        patient: patient,
        examiner: midwife,
        subjective: 'Keluhan lebih lama (demo)',
        createdAt: DateTime.utc(2026, 12, 16, 7, 30),
      );
      await prescriptionRepository.insert(
        Prescription(
          id: 'rx-newest',
          medicalRecordId: 'record-newest',
          patientId: DemoFixtures.patient3Id,
          medicineName: 'Obat Demo Baru',
          dosage: '1 tablet',
          frequencyPerDay: 2,
          durationDays: 5,
          reminderTimes: const <String>['08:00', '20:00'],
          startDate: DateTime(2026, 12, 17),
          createdAt: DateTime.utc(2026, 12, 17, 7, 30),
        ),
      );

      final timeline = await istoriaRepository.loadTimelineForPatient(
        DemoFixtures.patient3Id,
      );
      expect(timeline.map((entry) => entry.record.id).toList(), <String>[
        'record-newest',
        'record-older',
      ]);
      final newest = timeline.first;
      expect(newest.record.examinerName, DemoFixtures.midwifeName);
      expect(newest.record.examinerRole, UserRole.midwife);
      expect(newest.record.facilityName, DemoFixtures.midwifeFacility);
      expect(newest.prescriptions.map((item) => item.id).toList(), <String>[
        'rx-newest',
      ]);
      expect(timeline.last.prescriptions, isEmpty);
    },
  );

  test('resep milik pasien lain tidak ikut terpasang ke pemeriksaan', () async {
    final record = await medicalRecordRepository.findById(
      DemoFixtures.record1Id,
    );
    await prescriptionRepository.insert(
      Prescription(
        id: 'rx-foreign',
        medicalRecordId: record!.id,
        patientId: DemoFixtures.patient2Id,
        medicineName: 'Obat Pasien Lain',
        dosage: '1 tablet',
        frequencyPerDay: 1,
        durationDays: 1,
        startDate: DateTime(2026, 12, 17),
        createdAt: DateTime.utc(2026, 12, 17, 7, 30),
      ),
    );

    final timeline = await istoriaRepository.loadTimelineForPatient(
      DemoFixtures.patient1Id,
    );
    final record1 = timeline.singleWhere(
      (entry) => entry.record.id == DemoFixtures.record1Id,
    );
    expect(
      record1.prescriptions.any((item) => item.id == 'rx-foreign'),
      isFalse,
    );
  });
}
