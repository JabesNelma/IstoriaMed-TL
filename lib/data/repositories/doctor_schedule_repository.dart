import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../../core/utils/id_generator.dart';
import '../database/database_schema.dart';
import '../models/doctor_schedule.dart';
import '../models/enums.dart';
import 'base_repository.dart';

/// Repository CRUD dan filter untuk tabel `doctor_schedules`.
class DoctorScheduleRepository extends BaseRepository {
  DoctorScheduleRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<List<DoctorSchedule>> listByDate(DateTime date) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.doctorSchedulesTable,
      where: 'schedule_date = ?',
      whereArgs: <Object?>[DateCodec.formatDateOnly(date)],
      orderBy: 'start_time ASC, doctor_id ASC',
    );
    return rows.map(DoctorSchedule.fromMap).toList(growable: false);
  }

  /// Daftar jadwal pada [date] yang rentang jamnya mencakup [time] (`HH:mm`).
  Future<List<DoctorSchedule>> listByDateAndTime(
    DateTime date,
    String time,
  ) async {
    if (!DoctorSchedule.isValidTime(time)) {
      throw ArgumentError.value(time, 'time', 'Jam harus berformat HH:mm');
    }
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.doctorSchedulesTable,
      where: 'schedule_date = ? AND start_time <= ? AND end_time > ?',
      whereArgs: <Object?>[DateCodec.formatDateOnly(date), time, time],
      orderBy: 'start_time ASC, doctor_id ASC',
    );
    return rows.map(DoctorSchedule.fromMap).toList(growable: false);
  }

  Future<List<DoctorSchedule>> listByDoctorAndDate(
    String doctorId,
    DateTime date,
  ) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.doctorSchedulesTable,
      where: 'doctor_id = ? AND schedule_date = ?',
      whereArgs: <Object?>[doctorId, DateCodec.formatDateOnly(date)],
      orderBy: 'start_time ASC',
    );
    return rows.map(DoctorSchedule.fromMap).toList(growable: false);
  }

  Future<DoctorSchedule?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.doctorSchedulesTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return DoctorSchedule.fromMap(rows.first);
  }

  Future<DoctorSchedule> createSchedule({
    String? id,
    required String doctorId,
    required DateTime scheduleDate,
    required String startTime,
    required String endTime,
    required bool isPresent,
  }) async {
    await _ensureDoctor(doctorId);
    final schedule = DoctorSchedule(
      id: id ?? generateUuidV4(),
      doctorId: doctorId,
      scheduleDate: DateTime(
        scheduleDate.year,
        scheduleDate.month,
        scheduleDate.day,
      ),
      startTime: startTime,
      endTime: endTime,
      isPresent: isPresent,
      updatedAt: _clock().toUtc(),
    );
    final db = await this.db;
    await db.insert(
      DatabaseSchema.doctorSchedulesTable,
      schedule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return schedule;
  }

  Future<DoctorSchedule> updateSchedule(DoctorSchedule schedule) async {
    await _ensureDoctor(schedule.doctorId);
    final updated = DoctorSchedule(
      id: schedule.id,
      doctorId: schedule.doctorId,
      scheduleDate: DateTime(
        schedule.scheduleDate.year,
        schedule.scheduleDate.month,
        schedule.scheduleDate.day,
      ),
      startTime: schedule.startTime,
      endTime: schedule.endTime,
      isPresent: schedule.isPresent,
      updatedAt: _clock().toUtc(),
    );
    final db = await this.db;
    final count = await db.update(
      DatabaseSchema.doctorSchedulesTable,
      updated.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: <Object?>[updated.id],
    );
    if (count == 0) {
      throw StateError('Jadwal dokter tidak ditemukan: ${schedule.id}');
    }
    return updated;
  }

  Future<void> setAttendance(String id, {required bool isPresent}) async {
    final db = await this.db;
    final count = await db.update(
      DatabaseSchema.doctorSchedulesTable,
      <String, Object?>{
        'is_present': isPresent ? 1 : 0,
        'updated_at': DateCodec.formatTimestamp(_clock().toUtc()),
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    if (count == 0) {
      throw StateError('Jadwal dokter tidak ditemukan: $id');
    }
  }

  Future<void> deleteById(String id) async {
    final db = await this.db;
    await db.delete(
      DatabaseSchema.doctorSchedulesTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> _ensureDoctor(String doctorId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['id'],
      where: 'id = ? AND role = ?',
      whereArgs: <Object?>[doctorId, UserRole.doctor.dbValue],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw ArgumentError.value(
        doctorId,
        'doctorId',
        'Jadwal hanya dapat dibuat untuk akun dokter',
      );
    }
  }
}
