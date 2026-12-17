import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/reminder_constants.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/medical_record.dart';
import 'package:istoriamed_tl/data/models/notification.dart';
import 'package:istoriamed_tl/data/repositories/examination_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _clock = DateTime(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late UserRepository userRepository;
  late MedicalRecordRepository medicalRecordRepository;
  late PrescriptionRepository prescriptionRepository;
  late NotificationRepository notificationRepository;
  late ExaminationRepository examinationRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_save_exam_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => _clock,
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    userRepository = UserRepository(appDatabase);
    medicalRecordRepository = MedicalRecordRepository(
      appDatabase,
      clock: () => _clock,
    );
    prescriptionRepository = PrescriptionRepository(appDatabase);
    notificationRepository = NotificationRepository(
      appDatabase,
      clock: () => _clock,
    );
    examinationRepository = ExaminationRepository(
      appDatabase,
      clock: () => _clock,
    );
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'satu pemeriksaan menyimpan relasi record, resep, dan notifikasi atomik',
    () async {
      final patient = await userRepository.requireById(DemoFixtures.patient1Id);
      final doctor = await userRepository.requireById(DemoFixtures.doctorId);
      final beforeNotifications = await notificationRepository.listByUser(
        patient.id,
      );

      final saved = await examinationRepository.saveExamination(
        id: 'record-save-001',
        patient: patient,
        examiner: doctor,
        subjective: 'Demam tiga hari (demo)',
        bloodPressureSystolic: 120,
        bloodPressureDiastolic: 80,
        temperature: 38.2,
        weight: 57.5,
        pulse: 92,
        assessmentDiagnosis: 'ISPA',
        treatmentPlan: 'Istirahat dan banyak minum',
        nextCheckupDate: DateTime(2026, 12, 20),
        prescriptions: const <ExaminationPrescriptionInput>[
          ExaminationPrescriptionInput(
            id: 'rx-save-001',
            medicineName: 'Paracetamol (demo)',
            dosage: '500 mg',
            frequencyPerDay: 2,
            durationDays: 2,
            reminderTimes: <String>['08:00', '20:00'],
          ),
        ],
      );

      // Metadata audit diambil dari akun dokter aktif.
      expect(saved.record.patientId, patient.id);
      expect(saved.record.examinerId, doctor.id);
      expect(saved.record.examinerName, doctor.fullName);
      expect(saved.record.examinerRole, UserRole.doctor);
      expect(saved.record.facilityName, doctor.facilityName);
      expect(saved.record.createdAt, _clock.toUtc());

      final storedRecord = await medicalRecordRepository.findById(
        'record-save-001',
      );
      expect(storedRecord, isNotNull);
      expect(storedRecord!.examinerId, doctor.id);
      expect(storedRecord.examinerName, doctor.fullName);
      expect(storedRecord.examinerRole, UserRole.doctor);
      expect(storedRecord.facilityName, doctor.facilityName);

      // Resep terhubung ke pemeriksaan dan pasien yang benar.
      expect(saved.prescriptions, hasLength(1));
      final storedPrescriptions = await prescriptionRepository
          .listByMedicalRecord('record-save-001');
      expect(storedPrescriptions, hasLength(1));
      final storedPrescription = storedPrescriptions.single;
      expect(storedPrescription.id, 'rx-save-001');
      expect(storedPrescription.medicalRecordId, 'record-save-001');
      expect(storedPrescription.patientId, patient.id);
      expect(storedPrescription.medicineName, 'Paracetamol (demo)');
      expect(storedPrescription.startDate, DateTime(2026, 12, 17));
      expect(storedPrescription.reminderTimes, <String>['08:00', '20:00']);

      // Reminder kontrol otomatis + reminder obat sesuai reminder_times.
      final newNotifications = (await notificationRepository.listByUser(
        patient.id,
      )).where((n) => !beforeNotifications.any((b) => b.id == n.id)).toList();
      final checkup = newNotifications.singleWhere(
        (n) => n.type == NotificationType.checkup,
      );
      expect(checkup.medicalRecordId, 'record-save-001');
      expect(checkup.prescriptionId, isNull);
      expect(checkup.userId, patient.id);
      expect(checkup.scheduledTime.toLocal(), DateTime(2026, 12, 20, 9, 0));

      final medication = newNotifications
          .where((n) => n.type == NotificationType.medication)
          .toList();
      expect(medication, hasLength(2 * 2));
      expect(medication.every((n) => n.prescriptionId == 'rx-save-001'), true);
      expect(
        medication.every((n) => n.medicalRecordId == 'record-save-001'),
        isTrue,
      );
      expect(
        medication.map((n) => n.scheduledTime.toLocal().hour).toSet(),
        <int>{8, 20},
      );
      expect(
        medication.map((n) => n.scheduledTime.toLocal().day).toSet(),
        <int>{17, 18},
      );
      expect(saved.notifications, hasLength(5));
    },
  );

  test(
    'perawat/bidan menyimpan S/O tanpa A/P, resep, kontrol, atau notifikasi',
    () async {
      final patient = await userRepository.requireById(DemoFixtures.patient2Id);
      final nurse = await userRepository.requireById(DemoFixtures.nurseId);
      final beforeNotifications = await notificationRepository.listByUser(
        patient.id,
      );

      final saved = await examinationRepository.saveExamination(
        id: 'record-nurse-save-001',
        patient: patient,
        examiner: nurse,
        subjective: 'Kontrol tekanan darah (demo)',
        bloodPressureSystolic: 130,
        bloodPressureDiastolic: 85,
      );

      expect(saved.record.examinerRole, UserRole.nurse);
      expect(saved.record.assessmentDiagnosis, isNull);
      expect(saved.record.treatmentPlan, isNull);
      expect(saved.record.nextCheckupDate, isNull);
      expect(saved.prescriptions, isEmpty);
      expect(saved.notifications, isEmpty);
      expect(
        await prescriptionRepository.listByMedicalRecord(
          'record-nurse-save-001',
        ),
        isEmpty,
      );
      expect(
        await notificationRepository.listByUser(patient.id),
        hasLength(beforeNotifications.length),
      );

      // Role perawat ditolak bila mencoba mengisi A/P, resep, atau kontrol.
      await expectLater(
        examinationRepository.saveExamination(
          patient: patient,
          examiner: nurse,
          subjective: 'Tidak boleh',
          assessmentDiagnosis: 'ISPA',
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        examinationRepository.saveExamination(
          patient: patient,
          examiner: nurse,
          subjective: 'Tidak boleh',
          prescriptions: const <ExaminationPrescriptionInput>[
            ExaminationPrescriptionInput(
              medicineName: 'Obat',
              dosage: '1 tablet',
              frequencyPerDay: 1,
              durationDays: 1,
            ),
          ],
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        examinationRepository.saveExamination(
          patient: patient,
          examiner: nurse,
          subjective: 'Tidak boleh',
          nextCheckupDate: DateTime(2026, 12, 20),
        ),
        throwsA(isA<ArgumentError>()),
      );
    },
  );

  test(
    'kegagalan insert resep me-rollback seluruh transaksi pemeriksaan',
    () async {
      final patient = await userRepository.requireById(DemoFixtures.patient1Id);
      final doctor = await userRepository.requireById(DemoFixtures.doctorId);
      final beforeRecords = await medicalRecordRepository.listByPatient(
        patient.id,
      );
      final beforeNotifications = await notificationRepository.listByUser(
        patient.id,
      );

      await expectLater(
        examinationRepository.saveExamination(
          id: 'record-rollback-rx',
          patient: patient,
          examiner: doctor,
          subjective: 'Gagal simpan (demo)',
          nextCheckupDate: DateTime(2026, 12, 20),
          prescriptions: const <ExaminationPrescriptionInput>[
            ExaminationPrescriptionInput(
              // ID ini sudah dipakai seed `demo-rx-001` -> PK conflict.
              id: 'demo-rx-001',
              medicineName: 'Paracetamol (demo)',
              dosage: '500 mg',
              frequencyPerDay: 2,
              durationDays: 2,
              reminderTimes: <String>['08:00'],
            ),
          ],
        ),
        throwsA(isA<DatabaseException>()),
      );

      expect(
        await medicalRecordRepository.findById('record-rollback-rx'),
        isNull,
      );
      expect(
        await medicalRecordRepository.listByPatient(patient.id),
        hasLength(beforeRecords.length),
      );
      expect(
        await prescriptionRepository.listByMedicalRecord('record-rollback-rx'),
        isEmpty,
      );
      expect(
        await notificationRepository.listByUser(patient.id),
        hasLength(beforeNotifications.length),
      );
    },
  );

  test('kegagalan insert notifikasi me-rollback record dan resep', () async {
    final patient = await userRepository.requireById(DemoFixtures.patient1Id);
    final doctor = await userRepository.requireById(DemoFixtures.doctorId);
    final beforeNotifications = await notificationRepository.listByUser(
      patient.id,
    );

    // Notifikasi dengan ID deterministik yang sama sudah ada sehingga insert
    // reminder kontrol untuk record baru akan gagal.
    await notificationRepository.insert(
      Notification(
        id: 'notif-checkup-record-rollback-notif',
        userId: patient.id,
        medicalRecordId: DemoFixtures.record1Id,
        type: NotificationType.checkup,
        title: 'Penghalang demo',
        body: 'Penghalang demo',
        scheduledTime: DateTime.utc(2026, 12, 18, 1, 0),
        isCompleted: false,
        createdAt: _clock.toUtc(),
      ),
    );
    final beforeWithBlocker = await notificationRepository.listByUser(
      patient.id,
    );
    expect(beforeWithBlocker, hasLength(beforeNotifications.length + 1));

    await expectLater(
      examinationRepository.saveExamination(
        id: 'record-rollback-notif',
        patient: patient,
        examiner: doctor,
        subjective: 'Gagal notifikasi (demo)',
        nextCheckupDate: DateTime(2026, 12, 20),
        prescriptions: const <ExaminationPrescriptionInput>[
          ExaminationPrescriptionInput(
            id: 'rx-rollback-notif',
            medicineName: 'Paracetamol (demo)',
            dosage: '500 mg',
            frequencyPerDay: 1,
            durationDays: 1,
            reminderTimes: <String>['08:00'],
          ),
        ],
      ),
      throwsA(isA<DatabaseException>()),
    );

    expect(
      await medicalRecordRepository.findById('record-rollback-notif'),
      isNull,
    );
    expect(await prescriptionRepository.findById('rx-rollback-notif'), isNull);
    expect(
      await prescriptionRepository.listByMedicalRecord('record-rollback-notif'),
      isEmpty,
    );
    final after = await notificationRepository.listByUser(patient.id);
    expect(after, hasLength(beforeWithBlocker.length));
    expect(
      after.where((n) => n.prescriptionId == 'rx-rollback-notif'),
      isEmpty,
    );
    expect(
      after.where((n) => n.medicalRecordId == 'record-rollback-notif'),
      isEmpty,
    );
  });

  test(
    'repository menolak perubahan metadata audit dan delete pemeriksaan',
    () async {
      final original = await medicalRecordRepository.findById(
        DemoFixtures.record1Id,
      );
      expect(original, isNotNull);

      final tampered = original!;
      final modified = MedicalRecord(
        id: tampered.id,
        patientId: tampered.patientId,
        examinerId: 'examiner-palsu',
        examinerName: 'Pemeriksa Palsu',
        examinerRole: UserRole.midwife,
        facilityName: 'Fasilitas Palsu',
        subjective: tampered.subjective,
        bloodPressureSystolic: tampered.bloodPressureSystolic,
        bloodPressureDiastolic: tampered.bloodPressureDiastolic,
        temperature: tampered.temperature,
        weight: tampered.weight,
        pulse: tampered.pulse,
        assessmentDiagnosis: tampered.assessmentDiagnosis,
        treatmentPlan: tampered.treatmentPlan,
        nextCheckupDate: tampered.nextCheckupDate,
        createdAt: DateTime.utc(2030, 1, 1),
      );
      await expectLater(
        medicalRecordRepository.update(modified),
        throwsA(isA<UnsupportedError>()),
      );
      await expectLater(
        medicalRecordRepository.updateAuditMetadata(tampered.id),
        throwsA(isA<UnsupportedError>()),
      );
      await expectLater(
        medicalRecordRepository.deleteById(tampered.id),
        throwsA(isA<UnsupportedError>()),
      );
      await expectLater(
        examinationRepository.rejectUpdate(),
        throwsA(isA<UnsupportedError>()),
      );
      await expectLater(
        examinationRepository.rejectDelete(),
        throwsA(isA<UnsupportedError>()),
      );

      final stored = await medicalRecordRepository.findById(tampered.id);
      expect(stored, isNotNull);
      expect(stored!.examinerId, tampered.examinerId);
      expect(stored.examinerName, tampered.examinerName);
      expect(stored.examinerRole, tampered.examinerRole);
      expect(stored.facilityName, tampered.facilityName);
      expect(stored.createdAt, tampered.createdAt);
      expect(stored.subjective, tampered.subjective);
    },
  );

  test('validasi input pemeriksaan dan batas horizon reminder', () async {
    final patient = await userRepository.requireById(DemoFixtures.patient1Id);
    final doctor = await userRepository.requireById(DemoFixtures.doctorId);

    await expectLater(
      examinationRepository.saveExamination(
        patient: patient,
        examiner: patient,
        subjective: 'Tidak boleh',
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      examinationRepository.saveExamination(
        patient: patient,
        examiner: doctor,
        subjective: '   ',
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      examinationRepository.saveExamination(
        patient: patient,
        examiner: doctor,
        subjective: 'Kontrol lampau',
        nextCheckupDate: DateTime(2026, 12, 16),
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      examinationRepository.saveExamination(
        patient: patient,
        examiner: doctor,
        subjective: 'Resep rusak',
        prescriptions: const <ExaminationPrescriptionInput>[
          ExaminationPrescriptionInput(
            medicineName: 'Paracetamol',
            dosage: '500 mg',
            frequencyPerDay: 1,
            durationDays: 1,
            reminderTimes: <String>['25:00'],
          ),
        ],
      ),
      throwsA(isA<ArgumentError>()),
    );

    // Resep tanpa reminder_times tidak membuat notifikasi obat; horizon
    // reminder tetap dibatasi ReminderConstants.horizonDays.
    final saved = await examinationRepository.saveExamination(
      id: 'record-horizon-save-001',
      patient: patient,
      examiner: doctor,
      subjective: 'Resep panjang (demo)',
      prescriptions: const <ExaminationPrescriptionInput>[
        ExaminationPrescriptionInput(
          id: 'rx-horizon-save-001',
          medicineName: 'Obat Panjang (demo)',
          dosage: '1 tablet',
          frequencyPerDay: 1,
          durationDays: 30,
          reminderTimes: <String>['07:00'],
        ),
        ExaminationPrescriptionInput(
          id: 'rx-no-reminder-save-001',
          medicineName: 'Obat Tanpa Pengingat (demo)',
          dosage: '1 tablet',
          frequencyPerDay: 1,
          durationDays: 3,
        ),
      ],
    );
    expect(saved.notifications, hasLength(ReminderConstants.horizonDays));
    expect(
      saved.notifications.every(
        (n) => n.prescriptionId == 'rx-horizon-save-001',
      ),
      isTrue,
    );
    expect(
      await prescriptionRepository.findById('rx-no-reminder-save-001'),
      isNotNull,
    );
  });
}
