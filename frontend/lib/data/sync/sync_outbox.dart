import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';

/// Nama resource sinkronisasi yang kompatibel dengan backend `/sync`.
abstract final class SyncResources {
  static const String patients = 'patients';
  static const String medicalRecords = 'medical_records';
  static const String prescriptions = 'prescriptions';
  static const String notifications = 'notifications';
  static const String medicineStocks = 'medicine_stocks';
  static const String doctorSchedules = 'doctor_schedules';
  static const String users = 'users';

  static const List<String> pushOrder = <String>[
    patients,
    medicineStocks,
    doctorSchedules,
    medicalRecords,
    prescriptions,
    notifications,
  ];

  static String? tableFor(String resource) {
    return switch (resource) {
      patients => DatabaseSchema.usersTable,
      medicalRecords => DatabaseSchema.medicalRecordsTable,
      prescriptions => DatabaseSchema.prescriptionsTable,
      notifications => DatabaseSchema.notificationsTable,
      medicineStocks => DatabaseSchema.medicineStocksTable,
      doctorSchedules => DatabaseSchema.doctorSchedulesTable,
      users => DatabaseSchema.usersTable,
      _ => null,
    };
  }
}

/// Menyimpan perubahan lokal ke antrean outbox (idempotent per resource+id).
Future<void> enqueueOutbox(
  DatabaseExecutor db, {
  required String resource,
  required String clientId,
  String operation = 'upsert',
  Map<String, Object?>? payload,
  DateTime? updatedAt,
  String? error,
}) async {
  final now = (updatedAt ?? DateTime.now()).toUtc();
  final timestamp = DateCodec.formatTimestamp(now)!;
  await db.delete(
    DatabaseSchema.syncOutboxTable,
    where: 'resource = ? AND client_id = ?',
    whereArgs: <Object?>[resource, clientId],
  );
  await db.insert(DatabaseSchema.syncOutboxTable, <String, Object?>{
    'resource': resource,
    'client_id': clientId,
    'operation': operation,
    'payload': payload == null ? null : jsonEncode(payload),
    'updated_at': timestamp,
    'attempts': 0,
    'last_error': error,
    'created_at': timestamp,
  });
}

/// Menandai baris tabel lokal sebagai pending sinkronisasi.
Future<void> markLocalPending(
  DatabaseExecutor db,
  String table,
  String id, {
  DateTime? updatedAt,
  bool deleted = false,
}) async {
  final timestamp = DateCodec.formatTimestamp(
    (updatedAt ?? DateTime.now()).toUtc(),
  )!;
  final values = <String, Object?>{
    'client_id': id,
    'sync_status': 'pending',
    'updated_at': timestamp,
  };
  if (deleted) {
    values['deleted_at'] = timestamp;
  }
  await db.update(table, values, where: 'id = ?', whereArgs: <Object?>[id]);
}

class SyncOutboxEntry {
  const SyncOutboxEntry({
    required this.id,
    required this.resource,
    required this.clientId,
    required this.operation,
    required this.payload,
    required this.updatedAt,
    required this.attempts,
    required this.lastError,
  });

  final int id;
  final String resource;
  final String clientId;
  final String operation;
  final Map<String, Object?>? payload;
  final DateTime updatedAt;
  final int attempts;
  final String? lastError;

  factory SyncOutboxEntry.fromMap(Map<String, Object?> row) {
    final rawPayload = row['payload'] as String?;
    Map<String, Object?>? payload;
    if (rawPayload != null && rawPayload.isNotEmpty) {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map<String, Object?>) {
        payload = decoded;
      } else if (decoded is Map) {
        payload = decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    }
    return SyncOutboxEntry(
      id: row['id'] as int,
      resource: row['resource'] as String,
      clientId: row['client_id'] as String,
      operation: row['operation'] as String? ?? 'upsert',
      payload: payload,
      updatedAt: DateCodec.parseTimestamp(row['updated_at'] as String?)!,
      attempts: (row['attempts'] as int?) ?? 0,
      lastError: row['last_error'] as String?,
    );
  }
}

class SyncOutboxRepository {
  SyncOutboxRepository(this.database);

  final Database database;

  Future<List<SyncOutboxEntry>> list({
    String? resource,
    int limit = 100,
    bool includeFailed = false,
  }) async {
    final conditions = <String>[];
    final args = <Object?>[];
    if (resource != null) {
      conditions.add('resource = ?');
      args.add(resource);
    }
    if (!includeFailed) {
      conditions.add('last_error IS NULL');
    }
    final rows = await database.query(
      DatabaseSchema.syncOutboxTable,
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id ASC',
      limit: limit,
    );
    return rows.map(SyncOutboxEntry.fromMap).toList(growable: false);
  }

  Future<int> pendingCount() async {
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS c FROM ${DatabaseSchema.syncOutboxTable}',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<void> remove(int id) async {
    await database.delete(
      DatabaseSchema.syncOutboxTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> markPending(
    int id, {
    String? error,
    bool incrementAttempts = false,
  }) async {
    await database.rawUpdate(
      'UPDATE ${DatabaseSchema.syncOutboxTable} SET '
      '${incrementAttempts ? 'attempts = attempts + 1,' : ''} '
      'last_error = ? WHERE id = ?',
      <Object?>[error, id],
    );
  }
}
