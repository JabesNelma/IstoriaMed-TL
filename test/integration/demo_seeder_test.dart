import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/database_schema.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seeder.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _fixedSeedTime = DateTime(2026, 12, 17, 8, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late Database db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_seed_test_');
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => _fixedSeedTime,
    );
    db = await appDatabase.open();
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'fresh install hanya mengisi akun staf demo; data pasien/medis kosong',
    () async {
      final users = await db.query(DatabaseSchema.usersTable);
      final records = await db.query(DatabaseSchema.medicalRecordsTable);
      final prescriptions = await db.query(DatabaseSchema.prescriptionsTable);
      final notifications = await db.query(DatabaseSchema.notificationsTable);
      final stocks = await db.query(DatabaseSchema.medicineStocksTable);
      final schedules = await db.query(DatabaseSchema.doctorSchedulesTable);

      expect(users, hasLength(4));
      expect(records, isEmpty);
      expect(prescriptions, isEmpty);
      expect(notifications, isEmpty);
      expect(stocks, isEmpty);
      expect(schedules, isEmpty);

      final roleCounts = <String, int>{};
      for (final user in users) {
        expect(user['is_demo'], 1);
        final role = user['role'] as String;
        expect(<String>{'admin', 'doctor', 'nurse', 'midwife'}, contains(role));
        roleCounts[role] = (roleCounts[role] ?? 0) + 1;
      }
      expect(roleCounts, <String, int>{
        'admin': 1,
        'doctor': 1,
        'nurse': 1,
        'midwife': 1,
      });

      final settings = <String, String?>{
        for (final row in await db.query(DatabaseSchema.appSettingsTable))
          row['setting_key'] as String: row['setting_value'] as String?,
      };
      expect(
        settings[AppSettingsKeys.activeUserId],
        AppConstants.defaultActiveUserId,
      );
      expect(settings[AppSettingsKeys.activeUserId], DemoSeedData.adminId);
      expect(settings[AppSettingsKeys.locale], 'tet');
      expect(settings[AppSettingsKeys.themeMode], 'system');
      expect(settings[AppSettingsKeys.demoMode], 'true');
      expect(
        settings[AppSettingsKeys.demoSeedVersion],
        DemoSeeder.seedMarkerValue,
      );

      final activeUser = await db.query(
        DatabaseSchema.usersTable,
        where: 'id = ?',
        whereArgs: <Object?>[settings[AppSettingsKeys.activeUserId]],
      );
      expect(activeUser, hasLength(1));
      expect(activeUser.single['role'], 'admin');
      expect(activeUser.single['id'], DemoSeedData.adminId);
    },
  );

  test('akun staf seed memiliki role dan fasilitas valid', () async {
    final users = await db.query(DatabaseSchema.usersTable);
    final byRole = <String, Map<String, Object?>>{
      for (final user in users) user['role'] as String: user,
    };
    expect(byRole['admin']!['facility_name'], DemoSeedData.adminFacility);
    expect(byRole['doctor']!['facility_name'], DemoSeedData.doctorFacility);
    expect(byRole['nurse']!['facility_name'], DemoSeedData.nurseFacility);
    expect(byRole['midwife']!['facility_name'], DemoSeedData.midwifeFacility);
    expect(byRole['admin']!['medical_license_no'], isNull);
    for (final role in <String>['doctor', 'nurse', 'midwife']) {
      expect(byRole[role]!['medical_license_no'], isNotNull);
    }
  });

  test(
    'restart tidak menggandakan seed dan hanya berjalan di DB baru',
    () async {
      final before = <String>[
        for (final row in await db.query(DatabaseSchema.usersTable))
          row['id'] as String,
      ]..sort();
      expect(before, hasLength(4));

      await appDatabase.close();

      final reopened = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        clock: () => _fixedSeedTime.add(const Duration(days: 5)),
      );
      addTearDown(reopened.close);
      final reopenedDb = await reopened.open();

      expect(await reopenedDb.query(DatabaseSchema.usersTable), hasLength(4));
      expect(
        await reopenedDb.query(DatabaseSchema.medicalRecordsTable),
        isEmpty,
      );
      expect(
        await reopenedDb.query(DatabaseSchema.notificationsTable),
        isEmpty,
      );

      final seededAgain = await reopened.transaction(
        (txn) => DemoSeeder.seedIfNeeded(txn, now: _fixedSeedTime),
      );
      expect(seededAgain, isFalse);
      expect(await reopenedDb.query(DatabaseSchema.usersTable), hasLength(4));
    },
  );

  test('seeder idempotent meskipun marker dihapus', () async {
    await db.delete(
      DatabaseSchema.appSettingsTable,
      where: 'setting_key = ?',
      whereArgs: <Object?>[AppSettingsKeys.demoSeedVersion],
    );

    final seededAgain = await db.transaction(
      (txn) => DemoSeeder.seedIfNeeded(txn, now: _fixedSeedTime),
    );
    expect(seededAgain, isTrue);

    expect(await db.query(DatabaseSchema.usersTable), hasLength(4));
    expect(await db.query(DatabaseSchema.medicalRecordsTable), isEmpty);
    expect(await db.query(DatabaseSchema.notificationsTable), isEmpty);
    final marker = await db.query(
      DatabaseSchema.appSettingsTable,
      where: 'setting_key = ?',
      whereArgs: <Object?>[AppSettingsKeys.demoSeedVersion],
    );
    expect(marker.single['setting_value'], DemoSeeder.seedMarkerValue);
  });

  test('database lama yang bukan DB baru tidak di-seed saat dibuka', () async {
    final noSeedPath = p.join(tempDir.path, 'existing.db');
    final noSeed = AppDatabase(
      factory: databaseFactoryFfi,
      path: noSeedPath,
      seedOnCreate: false,
    );
    final noSeedDb = await noSeed.open();
    expect(await noSeedDb.query(DatabaseSchema.usersTable), isEmpty);
    await noSeed.close();

    final reopened = AppDatabase(
      factory: databaseFactoryFfi,
      path: noSeedPath,
      clock: () => _fixedSeedTime,
    );
    addTearDown(reopened.close);
    final reopenedDb = await reopened.open();
    expect(await reopenedDb.query(DatabaseSchema.usersTable), isEmpty);
    expect(await reopenedDb.query(DatabaseSchema.appSettingsTable), isEmpty);
  });

  test(
    'kegagalan di tengah seed me-rollback seluruh data dalam transaksi',
    () async {
      final rollbackPath = p.join(tempDir.path, 'rollback.db');
      final dbHolder = AppDatabase(
        factory: databaseFactoryFfi,
        path: rollbackPath,
        seedOnCreate: false,
      );
      final rollbackDb = await dbHolder.open();
      addTearDown(dbHolder.close);

      await rollbackDb.execute(
        'CREATE TRIGGER fail_settings BEFORE INSERT ON app_settings '
        "BEGIN SELECT RAISE(ABORT, 'gagal seed demo'); END",
      );

      await expectLater(
        rollbackDb.transaction(
          (txn) => DemoSeeder.seedIfNeeded(txn, now: _fixedSeedTime),
        ),
        throwsA(isA<DatabaseException>()),
      );

      expect(await rollbackDb.query(DatabaseSchema.usersTable), isEmpty);
      expect(
        await rollbackDb.query(DatabaseSchema.medicalRecordsTable),
        isEmpty,
      );
      expect(await rollbackDb.query(DatabaseSchema.appSettingsTable), isEmpty);
    },
  );
}
