import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/repositories/doctor_schedule_repository.dart';
import 'package:istoriamed_tl/data/repositories/medical_record_repository.dart';
import 'package:istoriamed_tl/data/repositories/medicine_stock_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _clock = DateTime.utc(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late UserRepository users;
  late MedicineStockRepository stocks;
  late DoctorScheduleRepository schedules;
  late MedicalRecordRepository records;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_admin_repo_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 8, 0),
    );
    await appDatabase.open();
    users = UserRepository(appDatabase, clock: () => _clock);
    stocks = MedicineStockRepository(appDatabase, clock: () => _clock);
    schedules = DoctorScheduleRepository(appDatabase, clock: () => _clock);
    records = MedicalRecordRepository(appDatabase, clock: () => _clock);
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('MedicineStockRepository', () {
    test(
      'CRUD, urutan nama, indikator stok menipis, dan penyesuaian stok',
      () async {
        final paracetamol = await stocks.createStock(
          medicineName: 'Paracetamol',
          quantity: 10,
          unit: 'tablet',
          minimumQuantity: 5,
        );
        final amoxicillin = await stocks.createStock(
          medicineName: 'Amoxicillin',
          quantity: 2,
          unit: 'kapsul',
          minimumQuantity: 5,
        );
        expect(paracetamol.isLowStock, isFalse);
        expect(amoxicillin.isLowStock, isTrue);
        expect((await stocks.listAll()).map((s) => s.medicineName).toList(), [
          'Amoxicillin',
          'Paracetamol',
        ]);

        final decreased = await stocks.adjustQuantity(paracetamol.id, -5);
        expect(decreased.quantity, 5);
        expect(decreased.isLowStock, isTrue);
        await expectLater(
          stocks.adjustQuantity(paracetamol.id, -6),
          throwsArgumentError,
        );
        expect((await stocks.requireById(paracetamol.id)).quantity, 5);

        final increased = await stocks.adjustQuantity(paracetamol.id, 7);
        expect(increased.quantity, 12);
        expect(increased.isLowStock, isFalse);

        final updated = await stocks.updateStock(
          amoxicillin.copyWith(
            medicineName: '  Amoxicillin 500  ',
            quantity: 20,
            unit: ' kapsul ',
            minimumQuantity: 10,
          ),
        );
        expect(updated.medicineName, 'Amoxicillin 500');
        expect(updated.unit, 'kapsul');
        expect(updated.isLowStock, isFalse);

        await stocks.deleteById(amoxicillin.id);
        expect(await stocks.findById(amoxicillin.id), isNull);
        expect(await stocks.listAll(), hasLength(1));

        await expectLater(
          stocks.createStock(
            medicineName: 'Valid',
            quantity: -1,
            unit: 'tablet',
            minimumQuantity: 0,
          ),
          throwsArgumentError,
        );
        await expectLater(
          stocks.createStock(
            medicineName: '  ',
            quantity: 1,
            unit: 'tablet',
            minimumQuantity: 0,
          ),
          throwsArgumentError,
        );
      },
    );
  });

  group('DoctorScheduleRepository', () {
    test('CRUD jadwal dokter, filter tanggal & jam, dan kehadiran', () async {
      final doctor = await users.requireById(DemoSeedData.doctorId);
      final morning = await schedules.createSchedule(
        doctorId: doctor.id,
        scheduleDate: DateTime(2026, 12, 17),
        startTime: '08:00',
        endTime: '12:00',
        isPresent: true,
      );
      final afternoon = await schedules.createSchedule(
        doctorId: doctor.id,
        scheduleDate: DateTime(2026, 12, 17),
        startTime: '13:00',
        endTime: '16:00',
        isPresent: false,
      );
      await schedules.createSchedule(
        doctorId: doctor.id,
        scheduleDate: DateTime(2026, 12, 18),
        startTime: '08:00',
        endTime: '12:00',
        isPresent: true,
      );

      final dayList = await schedules.listByDate(DateTime(2026, 12, 17));
      expect(dayList.map((s) => s.id), [morning.id, afternoon.id]);

      final activeMorning = await schedules.listByDateAndTime(
        DateTime(2026, 12, 17),
        '08:00',
      );
      expect(activeMorning.map((s) => s.id), [morning.id]);
      final activeNoon = await schedules.listByDateAndTime(
        DateTime(2026, 12, 17),
        '12:00',
      );
      expect(activeNoon, isEmpty, reason: 'Rentang memakai [mulai, selesai)');
      final activeAfternoon = await schedules.listByDateAndTime(
        DateTime(2026, 12, 17),
        '14:30',
      );
      expect(activeAfternoon.map((s) => s.id), [afternoon.id]);

      await schedules.setAttendance(afternoon.id, isPresent: true);
      expect((await schedules.findById(afternoon.id))!.isPresent, isTrue);

      final moved = await schedules.updateSchedule(
        morning.copyWith(startTime: '09:00', endTime: '11:30'),
      );
      expect(moved.startTime, '09:00');
      expect(moved.endTime, '11:30');
      expect(
        await schedules.listByDateAndTime(DateTime(2026, 12, 17), '08:30'),
        isEmpty,
      );

      await schedules.deleteById(morning.id);
      expect(await schedules.findById(morning.id), isNull);

      // Akun non-dokter ditolak sebagai pemilik jadwal.
      await expectLater(
        schedules.createSchedule(
          doctorId: DemoSeedData.adminId,
          scheduleDate: DateTime(2026, 12, 17),
          startTime: '08:00',
          endTime: '09:00',
          isPresent: true,
        ),
        throwsArgumentError,
      );
      // Jam tidak valid / mulai >= selesai ditolak.
      await expectLater(
        schedules.createSchedule(
          doctorId: doctor.id,
          scheduleDate: DateTime(2026, 12, 17),
          startTime: '10:00',
          endTime: '10:00',
          isPresent: true,
        ),
        throwsArgumentError,
      );
      await expectLater(
        schedules.createSchedule(
          doctorId: doctor.id,
          scheduleDate: DateTime(2026, 12, 17),
          startTime: '25:00',
          endTime: '26:00',
          isPresent: true,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Konsultasi hari ini', () {
    test(
      'hanya memuat record tanggal lokal hari ini dengan nama pasien',
      () async {
        final patient = await users.registerPatient(
          fullName: 'Pasien Konsultasi Demo',
          birthDate: DateTime(1992, 5, 5),
        );
        final doctor = await users.requireById(DemoSeedData.doctorId);
        await records.createExamination(
          id: 'today-1',
          patient: patient,
          examiner: doctor,
          subjective: 'Demam hari ini (demo)',
          assessmentDiagnosis: 'ISPA (demo)',
          createdAt: DateTime(2026, 12, 17, 8, 30).toUtc(),
        );
        await records.createExamination(
          id: 'today-2',
          patient: patient,
          examiner: doctor,
          subjective: 'Batuk hari ini (demo)',
          createdAt: DateTime(2026, 12, 17, 9, 45).toUtc(),
        );
        await records.createExamination(
          id: 'yesterday-1',
          patient: patient,
          examiner: doctor,
          subjective: 'Kemarin (demo)',
          createdAt: DateTime(2026, 12, 16, 23, 59).toUtc(),
        );
        await records.createExamination(
          id: 'tomorrow-1',
          patient: patient,
          examiner: doctor,
          subjective: 'Besok (demo)',
          createdAt: DateTime(2026, 12, 18, 0, 0).toUtc(),
        );

        final today = await records.listConsultationsOnLocalDay(
          DateTime(2026, 12, 17),
        );
        expect(today.map((e) => e.record.id).toList(), ['today-2', 'today-1']);
        expect(
          today.every((e) => e.patientName == 'Pasien Konsultasi Demo'),
          isTrue,
        );
        expect(today.first.record.assessmentDiagnosis, isNull);
        expect(today.last.record.assessmentDiagnosis, 'ISPA (demo)');
        expect(
          (await records.listConsultationsOnLocalDay(
            DateTime(2026, 12, 16),
          )).map((e) => e.record.id).toList(),
          ['yesterday-1'],
        );
      },
    );
  });

  test('admin repository tidak mengubah role akun saat operasi', () async {
    final admin = await users.requireById(DemoSeedData.adminId);
    expect(admin.role, UserRole.admin);
    expect(admin.isMedicalStaff, isFalse);
    await stocks.createStock(
      medicineName: 'Obat Uji',
      quantity: 1,
      unit: 'botol',
      minimumQuantity: 1,
    );
    final storedAdmin = await users.requireById(DemoSeedData.adminId);
    expect(storedAdmin.role, UserRole.admin);
    expect(await users.findByRole(UserRole.patient), isEmpty);
  });
}
