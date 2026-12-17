import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../../core/utils/id_generator.dart';
import '../database/database_schema.dart';
import '../models/doctor_schedule.dart';
import '../models/enums.dart';
import '../sync/sync_outbox.dart';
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
      where: 'schedule_date = ? AND deleted_at IS NULL',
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
      where:
          'schedule_date = ? AND deleted_at IS NULL AND start_time <= ? AND end_time > ?',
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
      where: 'doctor_id = ? AND schedule_date = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[doctorId, DateCodec.formatDateOnly(date)],
      orderBy: 'start_time ASC',
    );
    return rows.map(DoctorSchedule.fromMap).toList(growable: false);
  }

  Future<DoctorSchedule?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.doctorSchedulesTable,
      where: 'id = ? AND deleted_at IS NULL',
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
    final now = _clock().toUtc();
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
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    await transaction((txn) async {
      final map = schedule.toMap()
        ..['client_id'] = schedule.id
        ..['sync_status'] = SyncStatus.pending.dbValue
        ..['updated_at'] = DateCodec.formatTimestamp(now);
      await txn.insert(
        DatabaseSchema.doctorSchedulesTable,
        map,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.doctorSchedules,
        clientId: schedule.id,
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
    return schedule;
  }

  Future<DoctorSchedule> updateSchedule(DoctorSchedule schedule) async {
    await _ensureDoctor(schedule.doctorId);
    final now = _clock().toUtc();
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
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    await transaction((txn) async {
      final count = await txn.update(
        DatabaseSchema.doctorSchedulesTable,
        updated.toMap()
          ..remove('id')
          ..['client_id'] = updated.id
          ..['sync_status'] = SyncStatus.pending.dbValue
          ..['updated_at'] = DateCodec.formatTimestamp(now),
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[updated.id],
      );
      if (count == 0) {
        throw StateError('Jadwal dokter tidak ditemukan: ${schedule.id}');
      }
      await enqueueOutbox(
        txn,
        resource: SyncResources.doctorSchedules,
        clientId: updated.id,
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
    return updated;
  }

  Future<void> setAttendance(String id, {required bool isPresent}) async {
    final now = _clock().toUtc();
    await transaction((txn) async {
      final count = await txn.update(
        DatabaseSchema.doctorSchedulesTable,
        <String, Object?>{
          'is_present': isPresent ? 1 : 0,
          'updated_at': DateCodec.formatTimestamp(now),
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[id],
      );
      if (count == 0) {
        throw StateError('Jadwal dokter tidak ditemukan: $id');
      }
      await enqueueOutbox(
        txn,
        resource: SyncResources.doctorSchedules,
        clientId: id,
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
  }

  Future<void> deleteById(String id) async {
    final now = _clock().toUtc();
    final timestamp = DateCodec.formatTimestamp(now)!;
    await transaction((txn) async {
      final count = await txn.update(
        DatabaseSchema.doctorSchedulesTable,
        <String, Object?>{
          'deleted_at': timestamp,
          'updated_at': timestamp,
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[id],
      );
      if (count == 0) return;
      await enqueueOutbox(
        txn,
        resource: SyncResources.doctorSchedules,
        clientId: id,
        operation: 'delete',
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
  }

  Future<void> _ensureDoctor(String doctorId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['id'],
      where: 'id = ? AND role = ? AND deleted_at IS NULL',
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
