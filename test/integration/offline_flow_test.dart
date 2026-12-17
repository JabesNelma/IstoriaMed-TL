import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/examination_repository.dart';
import 'package:istoriamed_tl/data/repositories/home_repository.dart';
import 'package:istoriamed_tl/data/repositories/istoria_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/reminder_scheduler.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'seluruh flow utama berjalan dengan database lokal dan bertahan setelah reopen',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'istoriamed_tl_offline_flow_',
      );
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbPath = p.join(tempDir.path, AppDatabase.databaseName);
      final clock = DateTime(2026, 12, 17, 9, 0);

      AppDatabase openDatabase() => AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        clock: () => clock,
      );

      var database = openDatabase();
      final db = await database.open();
      await DemoFixtures.seedLegacyDemoData(db, now: clock);
      final controller = ActiveAccountController(database: database);
      await controller.load();
      expect(controller.activeUserId, DemoFixtures.patient1Id);
      expect(controller.role, UserRole.patient);

      // Alur pasien: Beranda, Istoria, dan Notifikasi.
      final home = await HomeRepository(
        database,
        clock: () => clock,
      ).loadSummaryForPatient(DemoFixtures.patient1Id);
      expect(home.medicationDoses, isNotEmpty);
      final timeline = await IstoriaRepository(
        database,
      ).loadTimelineForPatient(DemoFixtures.patient1Id);
      expect(timeline, isNotEmpty);
      await ReminderScheduler(
        database,
        clock: () => clock,
      ).ensureScheduledForPatient(DemoFixtures.patient1Id);
      final notifications = await NotificationRepository(
        database,
      ).listByUser(DemoFixtures.patient1Id);
      expect(notifications, isNotEmpty);
      await NotificationRepository(
        database,
        clock: () => clock,
      ).markCompleted(notifications.first.id);

      // Alur tenaga medis: ganti role, cari pasien, daftar pasien tanpa
      // telepon, lalu simpan pemeriksaan.
      await controller.switchToRole(UserRole.doctor);
      final users = UserRepository(database);
      final doctor = await users.requireById(DemoFixtures.doctorId);
      final found = await users.searchPatients(query: 'maria');
      expect(found.map((u) => u.id), contains(DemoFixtures.patient1Id));

      final patient = await users.registerPatient(
        fullName: 'Pasien Offline Demo',
        birthDate: DateTime(2001, 2, 3),
      );
      expect(patient.role, UserRole.patient);
      expect(patient.phone, isNull);

      final saved = await ExaminationRepository(database, clock: () => clock)
          .saveExamination(
            patient: patient,
            examiner: doctor,
            subjective: 'Demam offline (demo)',
            assessmentDiagnosis: 'ISPA (demo)',
            nextCheckupDate: DateTime(2026, 12, 24),
            prescriptions: const <ExaminationPrescriptionInput>[
              ExaminationPrescriptionInput(
                medicineName: 'Paracetamol (demo)',
                dosage: '1 tablet',
                frequencyPerDay: 3,
                durationDays: 3,
                reminderTimes: <String>['08:00', '20:00'],
              ),
            ],
          );
      expect(saved.prescriptions, hasLength(1));
      expect(saved.notifications, isNotEmpty);

      controller.dispose();
      await database.close();

      // Buka ulang database yang sama: data dan akun aktif tetap ada.
      database = openDatabase();
      await database.open();
      final reopened = ActiveAccountController(database: database);
      addTearDown(reopened.dispose);
      await reopened.load();
      expect(reopened.role, UserRole.doctor);
      final persistedPatient = await UserRepository(
        database,
      ).findPatientById(patient.id);
      expect(persistedPatient?.fullName, 'Pasien Offline Demo');
      final persistedTimeline = await IstoriaRepository(
        database,
      ).loadTimelineForPatient(patient.id);
      expect(persistedTimeline, hasLength(1));
      expect(persistedTimeline.single.record.id, saved.record.id);
      expect(persistedTimeline.single.prescriptions, hasLength(1));
      await database.close();
    },
  );
}
