import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/database_schema.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/notification.dart';
import 'package:istoriamed_tl/data/models/prescription.dart';
import 'package:istoriamed_tl/data/models/user.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/prescription_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedTime = DateTime(2026, 12, 17, 8, 0);
final _repoClock = DateTime.utc(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late Database db;
  late UserRepository userRepository;
  late MedicalRecordRepository medicalRecordRepository;
  late PrescriptionRepository prescriptionRepository;
  late NotificationRepository notificationRepository;
  late AppSettingsRepository settingsRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_repo_test_');
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => _seedTime,
    );
    db = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(db);
    userRepository = UserRepository(appDatabase);
    medicalRecordRepository = MedicalRecordRepository(
      appDatabase,
      clock: () => _repoClock,
    );
    prescriptionRepository = PrescriptionRepository(appDatabase);
    notificationRepository = NotificationRepository(
      appDatabase,
      clock: () => _repoClock,
    );
    settingsRepository = AppSettingsRepository(
      appDatabase,
      clock: () => _repoClock,
    );
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  User buildUser({
    required String id,
    required String fullName,
    required UserRole role,
    String? birthDate = '2000-01-01',
    int? birthYear = 2000,
    String? phone,
    String? facilityName,
  }) {
    final timestamp = DateTime.utc(2026, 12, 17, 8, 0);
    return User(
      id: id,
      fullName: fullName,
      birthDate: birthDate == null ? null : DateTime.parse(birthDate),
      birthYear: birthYear,
      phone: phone,
      role: role,
      facilityName: facilityName,
      isDemo: false,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  group('UserRepository', () {
    test('membaca user seed, nullability, dan tipe enum typed', () async {
      final patient1 = await userRepository.requireById(
        DemoFixtures.patient1Id,
      );
      expect(patient1.fullName, 'Maria da Costa Demo');
      expect(patient1.role, UserRole.patient);
      expect(patient1.gender, Gender.female);
      expect(patient1.bloodType, BloodType.oPositive);
      expect(patient1.birthDate, DateTime(1998, 4, 12));
      expect(patient1.isDemo, isTrue);

      final patient2 = await userRepository.requireById(
        DemoFixtures.patient2Id,
      );
      expect(patient2.allergies, isNull);
      expect(patient2.birthYear, 1954);

      final patient3 = await userRepository.requireById(
        DemoFixtures.patient3Id,
      );
      expect(patient3.bloodType, isNull);
      expect(patient3.allergies, isNotNull);

      final doctor = await userRepository.requireById(DemoFixtures.doctorId);
      expect(doctor.role, UserRole.doctor);
      expect(doctor.isMedicalStaff, isTrue);
      expect(doctor.facilityName, DemoFixtures.doctorFacility);
      expect(await userRepository.findById('tidak-ada'), isNull);

      final patients = await userRepository.findByRole(UserRole.patient);
      expect(patients, hasLength(3));
      final doctors = await userRepository.findByRole(UserRole.doctor);
      expect(doctors, hasLength(1));
    });

    test(
      'pencarian parsial nama case-insensitive dan filter tahun lahir',
      () async {
        final byPartial = await userRepository.searchPatients(query: 'mar');
        expect(byPartial.map((u) => u.id), <String>[DemoFixtures.patient1Id]);

        final byUpperCase = await userRepository.searchPatients(query: 'MAR');
        expect(byUpperCase.map((u) => u.id), <String>[DemoFixtures.patient1Id]);

        final byYear = await userRepository.searchPatients(birthYear: 1954);
        expect(byYear.map((u) => u.id), <String>[DemoFixtures.patient2Id]);

        final both = await userRepository.searchPatients(
          query: 'dom',
          birthYear: 1954,
        );
        expect(both.map((u) => u.id), <String>[DemoFixtures.patient2Id]);

        final noMatch = await userRepository.searchPatients(query: 'domingos');
        expect(noMatch, hasLength(1));
        expect(
          await userRepository.searchPatients(query: 'Rui'),
          isEmpty,
          reason: 'Tenaga medis tidak termasuk hasil pencarian pasien',
        );

        // Wildcard SQL harus diperlakukan sebagai karakter literal.
        expect(await userRepository.searchPatients(query: '%'), isEmpty);
        expect(await userRepository.searchPatients(query: '_'), isEmpty);

        // Filter tahun lahir tetap bekerja bila hanya birth_date yang terisi.
        await userRepository.insert(
          buildUser(
            id: 'patient-date-only',
            fullName: 'Pasien Tanggal Saja Demo',
            role: UserRole.patient,
            birthDate: '2000-05-05',
            birthYear: null,
          ),
        );
        final byDateYear = await userRepository.searchPatients(birthYear: 2000);
        expect(byDateYear.map((u) => u.id), <String>['patient-date-only']);

        final emptyQuery = await userRepository.searchPatients(query: '');
        expect(emptyQuery, hasLength(4));
        final ids = emptyQuery.map((u) => u.fullName).toList();
        final sorted = <String>[...ids]
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        expect(ids, sorted);
      },
    );

    test('filter tanggal lahir persis dan kombinasi filter', () async {
      final byExactDate = await userRepository.searchPatients(
        birthDate: DateTime(2005, 2, 20),
      );
      expect(byExactDate.map((u) => u.id), <String>[DemoFixtures.patient3Id]);

      final combined = await userRepository.searchPatients(
        query: 'mar',
        birthYear: 1998,
        birthDate: DateTime(1998, 4, 12),
      );
      expect(combined.map((u) => u.id), <String>[DemoFixtures.patient1Id]);

      final dateMismatch = await userRepository.searchPatients(
        query: 'mar',
        birthDate: DateTime(1998, 4, 13),
      );
      expect(dateMismatch, isEmpty);

      // Tanggal lahir dari filter tetap bekerja untuk pasien yang hanya punya
      // birth_date tanpa birth_year.
      await userRepository.insert(
        buildUser(
          id: 'patient-date-filter-demo',
          fullName: 'Pasien Filter Tanggal Demo',
          role: UserRole.patient,
          birthDate: '1977-07-07',
          birthYear: null,
        ),
      );
      final byDateOnly = await userRepository.searchPatients(
        birthDate: DateTime(1977, 7, 7),
      );
      expect(byDateOnly.map((u) => u.id), <String>['patient-date-filter-demo']);
    });

    test(
      'CRUD pengguna dan role tidak bisa diubah lewat update profil',
      () async {
        final newUser = buildUser(
          id: 'patient-new-001',
          fullName: 'Pasien Baru Demo',
          role: UserRole.patient,
          birthDate: null,
          birthYear: null,
          phone: null,
        );
        await userRepository.insert(newUser);
        final inserted = await userRepository.requireById('patient-new-001');
        expect(inserted.birthDate, isNull);
        expect(inserted.birthYear, isNull);
        expect(inserted.phone, isNull);
        expect(inserted.role, UserRole.patient);

        expect(
          () => userRepository.insert(newUser),
          throwsA(isA<DatabaseException>()),
        );

        final updated = User(
          id: newUser.id,
          fullName: 'Pasien Baru Diperbarui Demo',
          birthDate: DateTime(2001, 2, 3),
          birthYear: 2001,
          phone: '0000000000',
          role: UserRole.doctor,
          isDemo: true,
          createdAt: newUser.createdAt,
          updatedAt: DateTime.utc(2026, 12, 17, 10, 0),
        );
        await userRepository.updateProfile(updated);
        final refreshed = await userRepository.requireById(newUser.id);
        expect(refreshed.fullName, 'Pasien Baru Diperbarui Demo');
        expect(refreshed.birthDate, DateTime(2001, 2, 3));
        expect(refreshed.birthYear, 2001);
        expect(refreshed.phone, '0000000000');
        expect(refreshed.role, UserRole.patient);
        expect(refreshed.isDemo, isFalse);

        await userRepository.deleteById(newUser.id);
        expect(await userRepository.findById(newUser.id), isNull);
      },
    );

    test(
      'role admin valid, role tidak dikenal ditolak model dan constraint',
      () async {
        expect(UserRole.parse('admin'), UserRole.admin);
        expect(
          () => UserRole.parse('superadmin'),
          throwsA(isA<FormatException>()),
        );
        final rawUser = <String, Object?>{
          'id': 'invalid-role-user',
          'full_name': 'Invalid Role',
          'role': 'superadmin',
          'is_demo': 0,
          'created_at': '2026-12-17T08:00:00.000Z',
          'updated_at': '2026-12-17T08:00:00.000Z',
        };
        expect(
          () => db.insert(DatabaseSchema.usersTable, rawUser),
          throwsA(isA<DatabaseException>()),
        );
        await db.insert(DatabaseSchema.usersTable, <String, Object?>{
          ...rawUser,
          'id': 'valid-admin-user',
          'role': 'admin',
        });
        expect(
          (await UserRepository(
            appDatabase,
          ).requireById('valid-admin-user')).role,
          UserRole.admin,
        );
      },
    );
  });

  group('MedicalRecordRepository', () {
    test(
      'createExamination mengisi metadata audit dari akun pemeriksa',
      () async {
        final patient = await userRepository.requireById(
          DemoFixtures.patient1Id,
        );
        final doctor = await userRepository.requireById(DemoFixtures.doctorId);

        final record = await medicalRecordRepository.createExamination(
          id: 'record-new-001',
          patient: patient,
          examiner: doctor,
          subjective: 'Batuk kering (demo)',
          bloodPressureSystolic: 118,
          bloodPressureDiastolic: 78,
          temperature: 36.9,
          weight: 57.5,
          pulse: 80,
          assessmentDiagnosis: 'ISPA ringan (demo)',
          treatmentPlan: 'Istirahat (demo)',
          nextCheckupDate: DateTime(2026, 12, 24),
        );

        expect(record.patientId, patient.id);
        expect(record.examinerId, doctor.id);
        expect(record.examinerName, doctor.fullName);
        expect(record.examinerRole, UserRole.doctor);
        expect(record.facilityName, doctor.facilityName);
        expect(record.createdAt, _repoClock);
        expect(record.nextCheckupDate, DateTime(2026, 12, 24));

        final stored = await medicalRecordRepository.findById(record.id);
        expect(stored, isNotNull);
        expect(stored!.examinerName, doctor.fullName);
        expect(stored.examinerRole, UserRole.doctor);
        expect(stored.facilityName, doctor.facilityName);
        expect(stored.toMap()['created_at'], '2026-12-17T09:00:00.000Z');

        final patientRecords = await medicalRecordRepository.listByPatient(
          patient.id,
        );
        expect(patientRecords, hasLength(3));
        expect(patientRecords.first.id, 'record-new-001');
        expect(patientRecords.map((r) => r.id).toList(), <String>[
          'record-new-001',
          DemoFixtures.record2Id,
          DemoFixtures.record1Id,
        ]);

        final otherPatientRecords = await medicalRecordRepository.listByPatient(
          DemoFixtures.patient2Id,
        );
        expect(otherPatientRecords.map((r) => r.id), <String>[
          DemoFixtures.record3Id,
        ]);
        expect(
          (await medicalRecordRepository.listByExaminer(
            doctor.id,
          )).map((r) => r.id),
          containsAll(<String>[
            DemoFixtures.record1Id,
            DemoFixtures.record3Id,
            'record-new-001',
          ]),
        );
      },
    );

    test(
      'perawat/bidan hanya S/O; A/P ditolak; pasien tidak boleh menjadi pemeriksa',
      () async {
        final patient = await userRepository.requireById(
          DemoFixtures.patient1Id,
        );
        final nurse = await userRepository.requireById(DemoFixtures.nurseId);
        final midwife = await userRepository.requireById(
          DemoFixtures.midwifeId,
        );

        final nurseRecord = await medicalRecordRepository.createExamination(
          id: 'record-nurse-001',
          patient: patient,
          examiner: nurse,
          subjective: 'Pusing (demo)',
          bloodPressureSystolic: 125,
          bloodPressureDiastolic: 82,
        );
        expect(nurseRecord.examinerRole, UserRole.nurse);
        expect(nurseRecord.assessmentDiagnosis, isNull);
        expect(nurseRecord.treatmentPlan, isNull);

        final midwifeRecord = await medicalRecordRepository.createExamination(
          id: 'record-midwife-001',
          patient: patient,
          examiner: midwife,
          subjective: 'Kontrol (demo)',
        );
        expect(midwifeRecord.examinerRole, UserRole.midwife);

        for (final field in <String>['assessment', 'plan']) {
          await expectLater(
            medicalRecordRepository.createExamination(
              patient: patient,
              examiner: nurse,
              subjective: 'Pusing (demo)',
              assessmentDiagnosis: field == 'assessment' ? 'Hipertensi' : null,
              treatmentPlan: field == 'plan' ? 'Istirahat' : null,
            ),
            throwsA(isA<ArgumentError>()),
          );
        }

        await expectLater(
          medicalRecordRepository.createExamination(
            patient: patient,
            examiner: patient,
            subjective: 'Tidak boleh',
          ),
          throwsA(isA<ArgumentError>()),
        );

        final doctorWithoutFacility = buildUser(
          id: 'doctor-no-facility',
          fullName: 'Dokter Tanpa Fasilitas',
          role: UserRole.doctor,
          facilityName: null,
        );
        await expectLater(
          medicalRecordRepository.createExamination(
            patient: patient,
            examiner: doctorWithoutFacility,
            subjective: 'Tidak boleh',
          ),
          throwsA(isA<ArgumentError>()),
        );
      },
    );

    test(
      'foreign key menolak pemeriksaan untuk pasien yang tidak ada',
      () async {
        final orphanPatient = buildUser(
          id: 'patient-orphan',
          fullName: 'Pasien Belum Tersimpan',
          role: UserRole.patient,
        );
        final doctor = await userRepository.requireById(DemoFixtures.doctorId);
        await expectLater(
          medicalRecordRepository.createExamination(
            patient: orphanPatient,
            examiner: doctor,
            subjective: 'Demo',
          ),
          throwsA(isA<DatabaseException>()),
        );
      },
    );
  });

  group('PrescriptionRepository', () {
    test('insert, mapping reminder times, find, dan urutan list', () async {
      final record = (await medicalRecordRepository.listByPatient(
        DemoFixtures.patient1Id,
      )).lastWhere((r) => r.id == DemoFixtures.record1Id);
      expect(record.id, DemoFixtures.record1Id);

      final prescription = Prescription(
        id: 'rx-new-001',
        medicalRecordId: DemoFixtures.record1Id,
        patientId: DemoFixtures.patient1Id,
        medicineName: 'Obat Demo',
        dosage: '1 tablet',
        frequencyPerDay: 2,
        durationDays: 5,
        reminderTimes: const <String>['08:00', '20:00'],
        startDate: DateTime(2026, 12, 17),
        createdAt: DateTime.utc(2026, 12, 17, 9, 0),
      );
      await prescriptionRepository.insert(prescription);
      final stored = await prescriptionRepository.findById('rx-new-001');
      expect(stored, isNotNull);
      expect(stored!.reminderTimes, <String>['08:00', '20:00']);
      expect(stored.startDate, DateTime(2026, 12, 17));
      expect(stored.createdAt, DateTime.utc(2026, 12, 17, 9, 0));

      final withoutReminder = Prescription(
        id: 'rx-new-002',
        medicalRecordId: DemoFixtures.record1Id,
        patientId: DemoFixtures.patient1Id,
        medicineName: 'Obat Tanpa Reminder Demo',
        dosage: '1 tablet',
        frequencyPerDay: 1,
        durationDays: 2,
        reminderTimes: null,
        startDate: DateTime(2026, 12, 17),
        createdAt: DateTime.utc(2026, 12, 17, 9, 5),
      );
      await prescriptionRepository.insert(withoutReminder);
      final storedNoReminder = await prescriptionRepository.findById(
        'rx-new-002',
      );
      expect(storedNoReminder!.reminderTimes, isNull);

      final byRecord = await prescriptionRepository.listByMedicalRecord(
        DemoFixtures.record1Id,
      );
      expect(byRecord.map((r) => r.id).toList(), <String>[
        DemoFixtures.prescription1Id,
        'rx-new-001',
        'rx-new-002',
      ]);

      final byPatient = await prescriptionRepository.listByPatient(
        DemoFixtures.patient1Id,
      );
      expect(byPatient.map((r) => r.id), contains('rx-new-001'));
      expect(await prescriptionRepository.findById('tidak-ada'), isNull);
    });
  });

  group('NotificationRepository', () {
    test(
      'list terurut, filter status, markCompleted, update, delete',
      () async {
        final all = await notificationRepository.listByUser(
          DemoFixtures.patient1Id,
        );
        expect(all, isNotEmpty);
        final schedules = all.map((n) => n.scheduledTime).toList();
        final sorted = <DateTime>[...schedules]..sort();
        expect(schedules, sorted);

        final completed = await notificationRepository.listByUser(
          DemoFixtures.patient1Id,
          isCompleted: true,
        );
        expect(completed, hasLength(1));
        expect(completed.single.completedAt, isNotNull);

        final incomplete = await notificationRepository.listIncompleteByUser(
          DemoFixtures.patient1Id,
        );
        expect(incomplete.every((n) => !n.isCompleted), isTrue);
        expect(incomplete, hasLength(all.length - 1));

        final temp = Notification(
          id: 'notif-temp-001',
          userId: DemoFixtures.patient1Id,
          prescriptionId: DemoFixtures.prescription1Id,
          medicalRecordId: DemoFixtures.record1Id,
          type: NotificationType.medication,
          title: 'Pengingat sementara',
          body: 'Demo',
          scheduledTime: DateTime.utc(2026, 12, 18, 7, 0),
          isCompleted: false,
          createdAt: DateTime.utc(2026, 12, 17, 9, 0),
        );
        await notificationRepository.insert(temp);
        expect(
          (await notificationRepository.findById(temp.id))!.isCompleted,
          isFalse,
        );

        await notificationRepository.markCompleted(
          temp.id,
          completedAt: DateTime.utc(2026, 12, 18, 7, 5),
        );
        final completedTemp = await notificationRepository.findById(temp.id);
        expect(completedTemp!.isCompleted, isTrue);
        expect(completedTemp.completedAt, DateTime.utc(2026, 12, 18, 7, 5));

        final updatedTemp = Notification(
          id: temp.id,
          userId: temp.userId,
          prescriptionId: temp.prescriptionId,
          medicalRecordId: temp.medicalRecordId,
          type: temp.type,
          title: 'Judul diperbarui',
          body: 'Body diperbarui',
          scheduledTime: temp.scheduledTime,
          isCompleted: false,
          completedAt: null,
          createdAt: temp.createdAt,
        );
        await notificationRepository.update(updatedTemp);
        final afterUpdate = await notificationRepository.findById(temp.id);
        expect(afterUpdate!.title, 'Judul diperbarui');
        expect(afterUpdate.isCompleted, isFalse);
        expect(afterUpdate.completedAt, isNull);

        await notificationRepository.deleteById(temp.id);
        expect(await notificationRepository.findById(temp.id), isNull);
        expect(
          () => notificationRepository.markCompleted('tidak-ada'),
          throwsA(isA<StateError>()),
        );
      },
    );
  });

  group('AppSettingsRepository dan persistensi', () {
    test('CRUD setting dan setting akun aktif', () async {
      expect(
        await settingsRepository.getActiveUserId(),
        DemoFixtures.patient1Id,
      );
      await settingsRepository.setValue('theme_mode', 'dark');
      expect(await settingsRepository.getValue('theme_mode'), 'dark');
      await settingsRepository.setValue('theme_mode', 'light');
      expect(await settingsRepository.getValue('theme_mode'), 'light');
      await settingsRepository.deleteValue('theme_mode');
      expect(await settingsRepository.getValue('theme_mode'), isNull);

      await settingsRepository.setActiveUserId(DemoFixtures.doctorId);
      expect(await settingsRepository.getActiveUserId(), DemoFixtures.doctorId);
      expect(
        await settingsRepository.getValue(AppSettingsKeys.activeUserId),
        DemoFixtures.doctorId,
      );
    });

    test(
      'data dan akun aktif bertahan setelah database ditutup lalu dibuka',
      () async {
        await userRepository.insert(
          buildUser(
            id: 'patient-persist-001',
            fullName: 'Pasien Persisten Demo',
            role: UserRole.patient,
          ),
        );
        await settingsRepository.setActiveUserId('patient-persist-001');
        await appDatabase.close();

        final reopened = AppDatabase(
          factory: databaseFactoryFfi,
          path: dbPath,
          clock: () => _seedTime,
        );
        final reopenedDb = await reopened.open();
        final reopenedUsers = UserRepository(reopened);
        final reopenedSettings = AppSettingsRepository(reopened);

        expect(
          (await reopenedUsers.findById('patient-persist-001'))?.fullName,
          'Pasien Persisten Demo',
        );
        expect(await reopenedSettings.getActiveUserId(), 'patient-persist-001');
        expect((await reopenedDb.query(DatabaseSchema.usersTable)).length, 8);
        await reopened.close();
      },
    );
  });
}
