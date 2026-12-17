import 'package:sqflite/sqflite.dart';

import '../database_schema.dart';

/// Migration schema v2 -> v3: menambahkan metadata sinkronisasi offline-first
/// (client_id, remote_id, sync_status, sync_version, deleted_at, updated_at)
/// pada tabel yang disinkronkan serta tabel antrean `sync_outbox`.
///
/// Menggunakan `ALTER TABLE ADD COLUMN` sehingga data lama dipertahankan.
Future<void> migrateToV3(Database db) async {
  for (final table in DatabaseSchema.syncableTables) {
    await _addColumnIfMissing(db, table, 'client_id TEXT');
    await _addColumnIfMissing(db, table, 'remote_id TEXT');
    await _addColumnIfMissing(
      db,
      table,
      "sync_status TEXT NOT NULL DEFAULT 'synced'",
    );
    await _addColumnIfMissing(
      db,
      table,
      'sync_version INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(db, table, 'deleted_at TEXT');
  }
  for (final table in <String>[
    DatabaseSchema.medicalRecordsTable,
    DatabaseSchema.prescriptionsTable,
    DatabaseSchema.notificationsTable,
  ]) {
    await _addColumnIfMissing(db, table, 'updated_at TEXT');
    await db.execute(
      'UPDATE $table SET updated_at = created_at WHERE updated_at IS NULL',
    );
  }
  for (final table in DatabaseSchema.syncableTables) {
    await db.execute(
      'UPDATE $table SET client_id = id WHERE client_id IS NULL',
    );
  }
  for (final statement in DatabaseSchema.v3CreateStatements) {
    await db.execute(statement);
  }
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_medical_records_sync '
    'ON medical_records(sync_status, updated_at)',
  );
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_notifications_sync '
    'ON notifications(sync_status, updated_at)',
  );
}

Future<void> _addColumnIfMissing(
  Database db,
  String table,
  String columnDefinition,
) async {
  final columns = await db.rawQuery('PRAGMA table_info($table)');
  final name = columnDefinition.split(' ').first;
  final exists = columns.any((row) => row['name'] == name);
  if (!exists) {
    await db.execute('ALTER TABLE $table ADD COLUMN $columnDefinition');
  }
}
