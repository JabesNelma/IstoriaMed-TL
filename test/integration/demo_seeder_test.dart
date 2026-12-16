import 'dart:convert';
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
final _expectedNotificationCount =
    3 * 3 + 7 + 1 + 1; // rx-001 3 hari, rx-002 7 hari, kontrol, completed.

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
    'fresh install menjalankan seeder dengan jumlah data konsisten',
    () async {
      final users = await db.query(DatabaseSchema.usersTable);
      final records = await db.query(DatabaseSchema.medicalRecordsTable);
      final prescriptions = await db.query(DatabaseSchema.prescriptionsTable);
      final notifications = await db.query(DatabaseSchema.notificationsTable);

      expect(users, hasLength(6));
      expect(records, hasLength(3));
      expect(prescriptions, hasLength(2));
      expect(notifications, hasLength(_expectedNotificationCount));

      final roleCounts = <String, int>{};
      for (final user in users) {
        expect(user['is_demo'], 1);
        final role = user['role'] as String;
        expect(<String>{
          'patient',
          'doctor',
          'nurse',
          'midwife',
        }, contains(role));
        roleCounts[role] = (roleCounts[role] ?? 0) + 1;
      }
      expect(roleCounts, <String, int>{
        'patient': 3,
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
      expect(activeUser.single['role'], 'patient');
      expect(activeUser.single['id'], 'demo-patient-001');
    },
  );

  test('seluruh data seed terhubung dengan foreign key yang valid', () async {
    final users = await db.query(DatabaseSchema.usersTable);
    final usersById = <String, Map<String, Object?>>{
      for (final user in users) user['id'] as String: user,
    };

    final records = await db.query(DatabaseSchema.medicalRecordsTable);
    final recordsById = <String, Map<String, Object?>>{
      for (final record in records) record['id'] as String: record,
    };
    for (final record in records) {
      final patient = usersById[record['patient_id']];
      expect(patient, isNotNull);
      expect(patient!['role'], 'patient');

      final examiner = usersById[record['examiner_id']];
      expect(examiner, isNotNull);
      expect(<String>{
        'doctor',
        'nurse',
        'midwife',
      }, contains(examiner!['role']));
      expect(record['examiner_role'], examiner['role']);
      expect(record['examiner_name'], examiner['full_name']);
      expect(record['facility_name'], examiner['facility_name']);
    }

    final prescriptions = await db.query(DatabaseSchema.prescriptionsTable);
    final prescriptionsById = <String, Map<String, Object?>>{
      for (final prescription in prescriptions)
        prescription['id'] as String: prescription,
    };
    for (final prescription in prescriptions) {
      final record = recordsById[prescription['medical_record_id']];
      expect(record, isNotNull);
      expect(prescription['patient_id'], record!['patient_id']);
      expect(usersById[prescription['patient_id']]!['role'], 'patient');

      final times =
          jsonDecode(prescription['reminder_times'] as String) as List;
      expect(times, hasLength(prescription['frequency_per_day'] as int));
      for (final time in times) {
        expect(time, matches(RegExp(r'^\d{2}:\d{2}$')));
      }
    }

    final notifications = await db.query(DatabaseSchema.notificationsTable);
    var completedCount = 0;
    var checkupCount = 0;
    for (final notification in notifications) {
      final user = usersById[notification['user_id']];
      expect(user, isNotNull);
      expect(user!['role'], 'patient');

      final prescriptionId = notification['prescription_id'] as String?;
      final recordId = notification['medical_record_id'] as String?;
      final type = notification['type'] as String;
      if (type == 'medication') {
        expect(prescriptionId, isNotNull);
        final prescription = prescriptionsById[prescriptionId];
        expect(prescription, isNotNull);
        expect(prescription!['patient_id'], notification['user_id']);
      } else if (type == 'checkup') {
        expect(recordId, isNotNull);
        expect(
          notifications.where((n) => n['type'] == 'checkup'),
          hasLength(1),
        );
        checkupCount++;
      } else {
        fail('Tipe notifikasi tidak dikenal: $type');
      }
      if (recordId != null) {
        final record = recordsById[recordId];
        expect(record, isNotNull);
        expect(record!['patient_id'], notification['user_id']);
      }

      if (notification['is_completed'] == 1) {
        completedCount++;
        expect(notification['completed_at'], isNotNull);
      } else {
        expect(notification['is_completed'], 0);
        expect(notification['completed_at'], isNull);
      }
      expect(notification['title'] as String, isNotEmpty);
      expect(notification['body'] as String, isNotEmpty);
    }
    expect(completedCount, 1);
    expect(checkupCount, 1);

    final record2 = recordsById[DemoSeedData.record2Id]!;
    expect(record2['next_checkup_date'], '2026-12-20');
    final checkup = notifications.singleWhere(
      (notification) => notification['type'] == 'checkup',
    );
    expect(
      checkup['scheduled_time'],
      DateTime(2026, 12, 20, 9).toUtc().toIso8601String(),
    );
  });

  test('jadwal obat mengikuti reminder_times, durasi, dan horizon', () async {
    Future<List<Map<String, Object?>>> medicationRows(String prescriptionId) {
      return db.query(
        DatabaseSchema.notificationsTable,
        where: 'type = ? AND prescription_id = ? AND scheduled_time >= ?',
        whereArgs: <Object?>[
          'medication',
          prescriptionId,
          DateTime(2026, 12, 17).toUtc().toIso8601String(),
        ],
        orderBy: 'scheduled_time ASC',
      );
    }

    final rx1Rows = await medicationRows(DemoSeedData.prescription1Id);
    expect(rx1Rows, hasLength(9));
    final rx1Local = rx1Rows
        .map((row) => DateTime.parse(row['scheduled_time'] as String).toLocal())
        .toList();
    expect(rx1Local.map((dt) => dt.day).toSet(), <int>{17, 18, 19});
    expect(rx1Local.map((dt) => dt.hour).toSet(), <int>{7, 13, 19});
    expect(
      rx1Local.where((dt) => dt.year == 2026 && dt.month == 12 && dt.day == 17),
      hasLength(3),
    );

    final rx2Rows = await medicationRows(DemoSeedData.prescription2Id);
    expect(rx2Rows, hasLength(7));
    final rx2Local = rx2Rows
        .map((row) => DateTime.parse(row['scheduled_time'] as String).toLocal())
        .toList();
    expect(rx2Local.map((dt) => dt.day).toSet(), <int>{
      17,
      18,
      19,
      20,
      21,
      22,
      23,
    });
    expect(rx2Local.map((dt) => dt.hour).toSet(), <int>{8});

    // Validasi tidak ada duplikasi kombinasi user, prescription, type, waktu.
    final allMedication = await db.query(
      DatabaseSchema.notificationsTable,
      where: 'type = ?',
      whereArgs: <Object?>['medication'],
    );
    final combos = allMedication
        .map(
          (row) =>
              '${row['user_id']}|${row['prescription_id']}|${row['type']}|'
              '${row['scheduled_time']}',
        )
        .toList();
    expect(combos.toSet(), hasLength(combos.length));
  });

  test(
    'restart tidak menggandakan seed dan hanya berjalan di DB baru',
    () async {
      final before = <String>[
        for (final row in await db.query(DatabaseSchema.usersTable))
          row['id'] as String,
      ]..sort();
      expect(before, hasLength(6));

      await appDatabase.close();

      final reopened = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        clock: () => _fixedSeedTime.add(const Duration(days: 5)),
      );
      addTearDown(reopened.close);
      final reopenedDb = await reopened.open();

      expect(await reopenedDb.query(DatabaseSchema.usersTable), hasLength(6));
      expect(
        await reopenedDb.query(DatabaseSchema.medicalRecordsTable),
        hasLength(3),
      );
      expect(
        await reopenedDb.query(DatabaseSchema.prescriptionsTable),
        hasLength(2),
      );
      expect(
        await reopenedDb.query(DatabaseSchema.notificationsTable),
        hasLength(_expectedNotificationCount),
      );

      final seededAgain = await reopened.transaction(
        (txn) => DemoSeeder.seedIfNeeded(txn, now: _fixedSeedTime),
      );
      expect(seededAgain, isFalse);
      expect(
        await reopenedDb.query(DatabaseSchema.notificationsTable),
        hasLength(_expectedNotificationCount),
      );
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

    expect(await db.query(DatabaseSchema.usersTable), hasLength(6));
    expect(await db.query(DatabaseSchema.medicalRecordsTable), hasLength(3));
    expect(await db.query(DatabaseSchema.prescriptionsTable), hasLength(2));
    expect(
      await db.query(DatabaseSchema.notificationsTable),
      hasLength(_expectedNotificationCount),
    );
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
        'CREATE TRIGGER fail_notifications BEFORE INSERT ON notifications '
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
      expect(
        await rollbackDb.query(DatabaseSchema.prescriptionsTable),
        isEmpty,
      );
      expect(
        await rollbackDb.query(DatabaseSchema.notificationsTable),
        isEmpty,
      );
      expect(await rollbackDb.query(DatabaseSchema.appSettingsTable), isEmpty);
    },
  );
}
