import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/database_schema.dart';
import 'package:istoriamed_tl/data/database/migrations/schema_migrator.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _timestamp = '2026-12-17T08:00:00.000Z';
const _userId = 'migration-user-001';

Map<String, Object?> _userRow({
  String id = _userId,
  String role = 'patient',
  String fullName = 'Pasien Migrasi Demo',
  String? birthDate = '1999-01-02',
  int? birthYear = 1999,
}) {
  return <String, Object?>{
    'id': id,
    'full_name': fullName,
    'birth_date': birthDate,
    'birth_year': birthYear,
    'role': role,
    'is_demo': 1,
    'created_at': _timestamp,
    'updated_at': _timestamp,
  };
}

Future<Database> _openLegacyV1(
  String path, {
  required Future<void> Function(Database db) onCreateData,
}) async {
  final legacy = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 1,
      onConfigure: AppDatabase.configure,
      onCreate: (db, version) async {
        await AppDatabase.createSchema(db, version);
        await onCreateData(db);
      },
    ),
  );
  return legacy;
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_migration_');
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'database baru memakai schema v3 dan data bertahan setelah dibuka ulang',
    () async {
      expect(DatabaseSchema.version, 3);
      final first = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        seedOnCreate: false,
      );
      final firstDb = await first.open();
      expect(await firstDb.getVersion(), 3);
      await firstDb.insert('users', _userRow());
      await firstDb.insert('app_settings', <String, Object?>{
        'setting_key': 'locale',
        'setting_value': 'pt',
        'updated_at': _timestamp,
      });
      await first.close();

      final reopened = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        seedOnCreate: false,
      );
      addTearDown(reopened.close);
      final db = await reopened.open();

      expect(await db.getVersion(), DatabaseSchema.version);
      expect(
        (await db.rawQuery('PRAGMA foreign_keys')).single['foreign_keys'],
        1,
      );
      final users = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>[_userId],
      );
      expect(users, hasLength(1));
      expect(users.single['full_name'], 'Pasien Migrasi Demo');
      final settings = await db.query(
        'app_settings',
        where: 'setting_key = ?',
        whereArgs: <Object?>['locale'],
      );
      expect(settings.single['setting_value'], 'pt');
      for (final table in <String>[
        'medicine_stocks',
        'doctor_schedules',
        'sync_outbox',
      ]) {
        final rows = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
          <Object?>[table],
        );
        expect(rows, hasLength(1), reason: table);
      }
    },
  );

  test(
    'migration nyata v1 ke v3 mempertahankan data lama, menambah role admin, '
    'tabel operasional, dan metadata sync',
    () async {
      final legacy = await _openLegacyV1(
        dbPath,
        onCreateData: (db) async {
          await db.insert('users', _userRow());
          await db.insert(
            'users',
            _userRow(
              id: 'legacy-doctor-001',
              role: 'doctor',
              fullName: 'Dokter Lama Demo',
              birthDate: '1980-01-01',
              birthYear: 1980,
            ),
          );
          await db.insert('medical_records', <String, Object?>{
            'id': 'legacy-record-001',
            'patient_id': _userId,
            'examiner_id': 'legacy-doctor-001',
            'examiner_name': 'Dokter Lama Demo',
            'examiner_role': 'doctor',
            'facility_name': 'HNGV Dili',
            'subjective': 'Keluhan lama (demo)',
            'created_at': _timestamp,
          });
          await db.insert('app_settings', <String, Object?>{
            'setting_key': 'locale',
            'setting_value': 'pt',
            'updated_at': _timestamp,
          });
        },
      );
      expect(await legacy.getVersion(), 1);
      await legacy.close();

      final upgraded = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        seedOnCreate: false,
      );
      addTearDown(upgraded.close);
      final db = await upgraded.open();

      expect(await db.getVersion(), 3);
      expect(
        (await db.rawQuery('PRAGMA foreign_keys')).single['foreign_keys'],
        1,
      );
      final users = await db.query('users', orderBy: 'id ASC');
      expect(users, hasLength(2));
      expect(
        users.map((row) => row['role']),
        containsAll(<String>['patient', 'doctor']),
      );
      final records = await db.query('medical_records');
      expect(records, hasLength(1));
      expect(records.single['id'], 'legacy-record-001');
      expect(records.single['patient_id'], _userId);
      expect(records.single['sync_status'], 'synced');
      expect(records.single['client_id'], 'legacy-record-001');
      expect(records.single['updated_at'], _timestamp);

      // Role admin kini diterima CHECK constraint users.
      await db.insert(
        'users',
        _userRow(
          id: 'legacy-admin-001',
          role: 'admin',
          fullName: 'Admin Baru Demo',
          birthDate: '1985-02-02',
          birthYear: 1985,
        ),
      );
      final admin = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>['legacy-admin-001'],
      );
      expect(admin.single['role'], 'admin');

      // Index users dibuat ulang setelah rebuild.
      for (final index in <String>[
        'idx_users_full_name',
        'idx_users_birth_date',
        'idx_users_birth_year',
        'idx_users_role',
      ]) {
        final rows = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name = ?",
          <Object?>[index],
        );
        expect(rows, hasLength(1), reason: index);
      }

      // Tabel operasional baru dapat dipakai dan FK divalidasi.
      await db.insert('medicine_stocks', <String, Object?>{
        'id': 'stock-1',
        'medicine_name': 'Paracetamol',
        'quantity': 12,
        'unit': 'tablet',
        'minimum_quantity': 3,
        'updated_at': _timestamp,
      });
      await db.insert('doctor_schedules', <String, Object?>{
        'id': 'schedule-1',
        'doctor_id': 'legacy-doctor-001',
        'schedule_date': '2026-12-17',
        'start_time': '08:00',
        'end_time': '16:00',
        'is_present': 1,
        'updated_at': _timestamp,
      });
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);

      final settings = await db.query(
        'app_settings',
        where: 'setting_key = ?',
        whereArgs: <Object?>['locale'],
      );
      expect(settings.single['setting_value'], 'pt');
    },
  );

  test(
    'migration berurutan v1 ke v3 lewat onUpgrade mempertahankan data lama',
    () async {
      final legacy = await _openLegacyV1(
        dbPath,
        onCreateData: (db) async {
          await db.insert('users', _userRow());
          await db.insert('app_settings', <String, Object?>{
            'setting_key': 'active_user_id',
            'setting_value': _userId,
            'updated_at': _timestamp,
          });
        },
      );
      await legacy.close();

      final appliedOrder = <int>[];
      final migrator = SchemaMigrator(<int, SchemaMigration>{
        2: (db) async {
          appliedOrder.add(2);
          await db.execute('ALTER TABLE users ADD COLUMN migrated_note TEXT');
        },
        3: (db) async {
          appliedOrder.add(3);
          await db.execute(
            'CREATE TABLE audit_marker '
            '(id TEXT PRIMARY KEY NOT NULL, note TEXT)',
          );
          await db.execute(
            'CREATE INDEX idx_audit_marker_note ON audit_marker(note)',
          );
        },
      });

      final upgraded = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 3,
          onConfigure: AppDatabase.configure,
          onUpgrade: migrator.migrate,
        ),
      );
      addTearDown(upgraded.close);

      expect(appliedOrder, <int>[2, 3]);
      expect(await upgraded.getVersion(), 3);

      final user = (await upgraded.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>[_userId],
      )).single;
      expect(user['full_name'], 'Pasien Migrasi Demo');
      expect(user.containsKey('migrated_note'), isTrue);
      expect(user['migrated_note'], isNull);

      final setting = (await upgraded.query(
        'app_settings',
        where: 'setting_key = ?',
        whereArgs: <Object?>['active_user_id'],
      )).single;
      expect(setting['setting_value'], _userId);

      final tables = await upgraded.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
        <Object?>['audit_marker'],
      );
      expect(tables, hasLength(1));
      final indexes = await upgraded.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name = ?",
        <Object?>['idx_audit_marker_note'],
      );
      expect(indexes, hasLength(1));
    },
  );

  test(
    'upgradeSchema no-op saat versi sama dan menolak migration hilang',
    () async {
      final database = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        seedOnCreate: false,
      );
      addTearDown(database.close);
      final db = await database.open();
      expect(await db.getVersion(), 3);
      await db.insert('users', _userRow());

      await AppDatabase.upgradeSchema(db, 3, 3);
      expect(await db.getVersion(), 3);

      await expectLater(
        AppDatabase.upgradeSchema(db, 1, 4),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        AppDatabase.upgradeSchema(db, 3, 1),
        throwsA(isA<ArgumentError>()),
      );

      final rows = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>[_userId],
      );
      expect(rows, hasLength(1));
    },
  );

  test('database seed staf bertahan setelah migration runner siap', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => DateTime(2026, 12, 17, 8, 0),
    );
    final db = await database.open();
    final userCountBefore = (await db.query('users')).length;
    expect(userCountBefore, 4);
    expect(
      await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>[DemoSeedData.adminId],
      ),
      hasLength(1),
    );
    await database.close();

    final reopened = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    addTearDown(reopened.close);
    final reopenedDb = await reopened.open();
    expect((await reopenedDb.query('users')).length, userCountBefore);
    expect(await reopenedDb.getVersion(), DatabaseSchema.version);
  });
}
