import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';
import '../models/notification.dart';
import 'base_repository.dart';

/// Repository untuk tabel `notifications`.
class NotificationRepository extends BaseRepository {
  NotificationRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<void> insert(Notification notification) async {
    final db = await this.db;
    await db.insert(
      DatabaseSchema.notificationsTable,
      notification.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<Notification?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.notificationsTable,
      where: 'id = ?',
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
    final conditions = <String>['user_id = ?'];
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
      where: 'user_id = ? AND scheduled_time >= ? AND scheduled_time < ?',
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
    final updated = await db.update(
      DatabaseSchema.notificationsTable,
      <String, Object?>{'is_completed': 1, 'completed_at': timestamp},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    if (updated == 0) {
      throw StateError('Notifikasi tidak ditemukan: $id');
    }
  }

  /// Memperbarui isi notifikasi yang boleh diubah (tanpa membuat ulang).
  Future<void> update(Notification notification) async {
    final db = await this.db;
    final updated = await db.update(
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
      },
      where: 'id = ?',
      whereArgs: <Object?>[notification.id],
    );
    if (updated == 0) {
      throw StateError('Notifikasi tidak ditemukan: ${notification.id}');
    }
  }

  Future<void> deleteById(String id) async {
    final db = await this.db;
    await db.delete(
      DatabaseSchema.notificationsTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
