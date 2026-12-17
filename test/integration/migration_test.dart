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

Map<String, Object?> _userRow() {
  return <String, Object?>{
    'id': _userId,
    'full_name': 'Pasien Migrasi Demo',
    'birth_date': '1999-01-02',
    'birth_year': 1999,
    'role': 'patient',
    'is_demo': 1,
    'created_at': _timestamp,
    'updated_at': _timestamp,
  };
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
    'database v1 dibuka ulang tanpa upgrade dan data lama tetap utuh',
    () async {
      final first = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        seedOnCreate: false,
      );
      final firstDb = await first.open();
      expect(await firstDb.getVersion(), 1);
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
    },
  );

  test(
    'migration berurutan v1 ke v3 lewat onUpgrade mempertahankan data lama',
    () async {
      final legacyOptionsForV1 = OpenDatabaseOptions(
        version: 1,
        onConfigure: AppDatabase.configure,
        onCreate: (db, version) => AppDatabase.createSchema(db, version),
      );
      final legacy = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: legacyOptionsForV1,
      );
      await legacy.insert('users', _userRow());
      await legacy.insert('app_settings', <String, Object?>{
        'setting_key': 'active_user_id',
        'setting_value': _userId,
        'updated_at': _timestamp,
      });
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
      await db.insert('users', _userRow());

      await AppDatabase.upgradeSchema(db, 1, 1);
      expect(await db.getVersion(), 1);

      await expectLater(
        AppDatabase.upgradeSchema(db, 1, 2),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        AppDatabase.upgradeSchema(db, 2, 1),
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

  test('database seed lengkap bertahan setelah migration runner siap tetapi '
      'tidak ada migration yang dijalankan', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => DateTime(2026, 12, 17, 8, 0),
    );
    final db = await database.open();
    final userCountBefore = (await db.query('users')).length;
    expect(userCountBefore, 6);
    expect(
      (await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>[DemoSeedData.patient1Id],
      )),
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
