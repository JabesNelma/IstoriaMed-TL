import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../models/notification.dart';
import '../sync/sync_outbox.dart';
import 'base_repository.dart';

/// Repository untuk tabel `notifications`.
class NotificationRepository extends BaseRepository {
  NotificationRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<void> insert(Notification notification) async {
    await transaction((txn) async {
      await _insertWithSync(txn, notification);
    });
    database.notifyLocalWrite();
  }

  Future<bool> _isPatientUser(DatabaseExecutor db, String userId) async {
    final rows = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['role'],
      where: 'id = ?',
      whereArgs: <Object?>[userId],
      limit: 1,
    );
    return rows.isNotEmpty && rows.first['role'] == UserRole.patient.dbValue;
  }

  Future<void> _insertWithSync(
    DatabaseExecutor db,
    Notification notification,
  ) async {
    final now = _clock().toUtc();
    final map = notification.toMap()
      ..['client_id'] = notification.id
      ..['sync_status'] = SyncStatus.pending.dbValue
      ..['updated_at'] = DateCodec.formatTimestamp(now);
    await db.insert(
      DatabaseSchema.notificationsTable,
      map,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    if (await _isPatientUser(db, notification.userId)) {
      await enqueueOutbox(
        db,
        resource: SyncResources.notifications,
        clientId: notification.id,
        updatedAt: now,
      );
    }
  }

  Future<Notification?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.notificationsTable,
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Notification.fromMap(rows.first);
  }

  Future<List<Notification>> listByUser(
    String userId, {
    bool? isCompleted,
  }) async {
    final db = await this.db;
    final conditions = <String>['user_id = ?', 'deleted_at IS NULL'];
    final args = <Object?>[userId];
    if (isCompleted != null) {
      conditions.add('is_completed = ?');
      args.add(isCompleted ? 1 : 0);
    }
    final rows = await db.query(
      DatabaseSchema.notificationsTable,
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'scheduled_time ASC, id ASC',
    );
    return rows.map(Notification.fromMap).toList(growable: false);
  }

  Future<List<Notification>> listIncompleteByUser(String userId) {
    return listByUser(userId, isCompleted: false);
  }

  /// Daftar notifikasi milik [userId] dengan `scheduled_time` pada rentang
  /// `[startUtc, endUtc)`.
  ///
  /// Timestamp disimpan dalam ISO-8601 UTC sehingga perbandingan teks
  /// konsisten untuk format yang sama.
  Future<List<Notification>> listByUserScheduledBetween(
    String userId, {
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.notificationsTable,
      where:
          'user_id = ? AND deleted_at IS NULL AND scheduled_time >= ? AND scheduled_time < ?',
      whereArgs: <Object?>[
        userId,
        DateCodec.formatTimestamp(startUtc),
        DateCodec.formatTimestamp(endUtc),
      ],
      orderBy: 'scheduled_time ASC, id ASC',
    );
    return rows.map(Notification.fromMap).toList(growable: false);
  }

  /// Menandai notifikasi selesai dan mengisi `completed_at`.
  Future<void> markCompleted(String id, {DateTime? completedAt}) async {
    final db = await this.db;
    final timestamp = (completedAt ?? _clock()).toUtc().toIso8601String();
    final rows = await db.query(
      DatabaseSchema.notificationsTable,
      columns: <String>['user_id'],
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Notifikasi tidak ditemukan: $id');
    }
    final userId = rows.first['user_id'] as String;
    await transaction((txn) async {
      await txn.update(
        DatabaseSchema.notificationsTable,
        <String, Object?>{
          'is_completed': 1,
          'completed_at': timestamp,
          'updated_at': timestamp,
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      if (await _isPatientUser(txn, userId)) {
        await enqueueOutbox(
          txn,
          resource: SyncResources.notifications,
          clientId: id,
          updatedAt: completedAt ?? _clock(),
        );
      }
    });
    database.notifyLocalWrite();
  }

  /// Memperbarui isi notifikasi yang boleh diubah (tanpa membuat ulang).
  Future<void> update(Notification notification) async {
    final now = _clock().toUtc();
    await transaction((txn) async {
      final updated = await txn.update(
        DatabaseSchema.notificationsTable,
        <String, Object?>{
          'prescription_id': notification.prescriptionId,
          'medical_record_id': notification.medicalRecordId,
          'type': notification.type.dbValue,
          'title': notification.title,
          'body': notification.body,
          'scheduled_time': notification.toMap()['scheduled_time'],
          'is_completed': notification.isCompleted ? 1 : 0,
          'completed_at': notification.toMap()['completed_at'],
          'updated_at': DateCodec.formatTimestamp(now),
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[notification.id],
      );
      if (updated == 0) {
        throw StateError('Notifikasi tidak ditemukan: ${notification.id}');
      }
      if (await _isPatientUser(txn, notification.userId)) {
        await enqueueOutbox(
          txn,
          resource: SyncResources.notifications,
          clientId: notification.id,
          updatedAt: now,
        );
      }
    });
    database.notifyLocalWrite();
  }

  Future<void> deleteById(String id) async {
    final now = _clock().toUtc();
    final timestamp = DateCodec.formatTimestamp(now)!;
    await transaction((txn) async {
      final rows = await txn.query(
        DatabaseSchema.notificationsTable,
        columns: <String>['user_id'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final userId = rows.first['user_id'] as String;
      await txn.update(
        DatabaseSchema.notificationsTable,
        <String, Object?>{
          'deleted_at': timestamp,
          'updated_at': timestamp,
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      if (await _isPatientUser(txn, userId)) {
        await enqueueOutbox(
          txn,
          resource: SyncResources.notifications,
          clientId: id,
          operation: 'delete',
          updatedAt: now,
        );
      }
    });
    database.notifyLocalWrite();
  }
}
