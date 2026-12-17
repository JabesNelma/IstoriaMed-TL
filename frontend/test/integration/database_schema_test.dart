import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/database_schema.dart';
import 'package:istoriamed_tl/data/repositories/base_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _createdAt = '2026-12-16T08:30:00.000Z';

Map<String, Object?> _userRow({
  String id = 'demo-patient-001',
  String fullName = 'Maria da Costa Demo',
  String role = 'patient',
  String? birthDate = '1998-04-12',
  int? birthYear = 1998,
  Object? isDemo = 1,
  Object? gender = 'female',
}) {
  return <String, Object?>{
    'id': id,
    'full_name': fullName,
    'birth_date': birthDate,
    'birth_year': birthYear,
    'gender': gender,
    'role': role,
    'is_demo': isDemo,
    'created_at': _createdAt,
    'updated_at': _createdAt,
  };
}

Map<String, Object?> _recordRow({
  String id = 'demo-record-001',
  String patientId = 'demo-patient-001',
  String examinerId = 'demo-doctor-001',
  Object? systolic = 120,
}) {
  return <String, Object?>{
    'id': id,
    'patient_id': patientId,
    'examiner_id': examinerId,
    'examiner_name': 'Dr. Rui Martins Demo',
    'examiner_role': 'doctor',
    'facility_name': 'HNGV Dili',
    'subjective': 'Demam dan batuk sejak dua hari (demo)',
    'blood_pressure_systolic': systolic,
    'created_at': _createdAt,
  };
}

Map<String, Object?> _prescriptionRow({
  String id = 'demo-rx-001',
  String medicalRecordId = 'demo-record-001',
  String patientId = 'demo-patient-001',
  Object? frequency = 3,
  Object? duration = 3,
}) {
  return <String, Object?>{
    'id': id,
    'medical_record_id': medicalRecordId,
    'patient_id': patientId,
    'medicine_name': 'Paracetamol (demo)',
    'dosage': 'Sesuai instruksi demo',
    'frequency_per_day': frequency,
    'duration_days': duration,
    'reminder_times': '["07:00","13:00","19:00"]',
    'start_date': '2026-12-10',
    'created_at': _createdAt,
  };
}

class _TestRepository extends BaseRepository {
  _TestRepository(super.database);
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late Database db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_db_test_');
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      seedOnCreate: false,
    );
    db = await appDatabase.open();
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> seedParentUsers(DatabaseExecutor executor) async {
    await executor.insert(
      'users',
      _userRow(id: 'demo-patient-001', role: 'patient'),
    );
    await executor.insert(
      'users',
      _userRow(
        id: 'demo-doctor-001',
        fullName: 'Dr. Rui Martins Demo',
        role: 'doctor',
        birthDate: '1985-06-10',
        birthYear: 1985,
        gender: 'male',
      ),
    );
  }

  test(
    'database baru dibuat dengan nama stabil dan schema version 3',
    () async {
      expect(AppConstants.databaseName, 'istoriamed_tl.db');
      expect(File(dbPath).existsSync(), isTrue);

      expect(await db.getVersion(), DatabaseSchema.version);
      expect(await db.getVersion(), 3);
      final rows = await db.rawQuery('PRAGMA user_version');
      expect(rows.single['user_version'], 3);
    },
  );

  test('semua tabel dan kolom schema v3 tersedia', () async {
    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%'",
    );
    final tables = tableRows.map((row) => row['name'] as String).toSet();
    expect(tables, containsAll(DatabaseSchema.tableNames));

    const expectedColumns = <String, List<String>>{
      'users': <String>[
        'id',
        'full_name',
        'birth_date',
        'birth_year',
        'gender',
        'blood_type',
        'allergies',
        'municipality',
        'postu',
        'suco',
        'aldeia',
        'phone',
        'fingerprint_token',
        'role',
        'medical_license_no',
        'facility_name',
        'is_demo',
        'created_at',
        'updated_at',
        'client_id',
        'remote_id',
        'sync_status',
        'sync_version',
        'deleted_at',
      ],
      'medical_records': <String>[
        'id',
        'patient_id',
        'examiner_id',
        'examiner_name',
        'examiner_role',
        'facility_name',
        'subjective',
        'blood_pressure_systolic',
        'blood_pressure_diastolic',
        'temperature',
        'weight',
        'pulse',
        'assessment_diagnosis',
        'treatment_plan',
        'next_checkup_date',
        'created_at',
        'client_id',
        'remote_id',
        'sync_status',
        'sync_version',
        'deleted_at',
        'updated_at',
      ],
      'prescriptions': <String>[
        'id',
        'medical_record_id',
        'patient_id',
        'medicine_name',
        'dosage',
        'frequency_per_day',
        'duration_days',
        'reminder_times',
        'start_date',
        'created_at',
        'client_id',
        'remote_id',
        'sync_status',
        'sync_version',
        'deleted_at',
        'updated_at',
      ],
      'notifications': <String>[
        'id',
        'user_id',
        'prescription_id',
        'medical_record_id',
        'type',
        'title',
        'body',
        'scheduled_time',
        'is_completed',
        'completed_at',
        'created_at',
        'client_id',
        'remote_id',
        'sync_status',
        'sync_version',
        'deleted_at',
        'updated_at',
      ],
      'app_settings': <String>['setting_key', 'setting_value', 'updated_at'],
      'medicine_stocks': <String>[
        'id',
        'medicine_name',
        'quantity',
        'unit',
        'minimum_quantity',
        'updated_at',
        'client_id',
        'remote_id',
        'sync_status',
        'sync_version',
        'deleted_at',
      ],
      'doctor_schedules': <String>[
        'id',
        'doctor_id',
        'schedule_date',
        'start_time',
        'end_time',
        'is_present',
        'updated_at',
        'client_id',
        'remote_id',
        'sync_status',
        'sync_version',
        'deleted_at',
      ],
      'sync_outbox': <String>[
        'id',
        'resource',
        'client_id',
        'operation',
        'payload',
        'updated_at',
        'attempts',
        'last_error',
        'created_at',
      ],
    };

    for (final entry in expectedColumns.entries) {
      final columns = await db.rawQuery('PRAGMA table_info(${entry.key})');
      expect(
        columns.map((row) => row['name'] as String).toList(),
        entry.value,
        reason: 'Kolom tabel ${entry.key} harus sesuai SCHEMA.md',
      );
    }
  });

  test('index penting dan foreign key metadata tersedia', () async {
    final indexRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index' "
      "AND name NOT LIKE 'sqlite_%'",
    );
    final indexes = indexRows.map((row) => row['name'] as String).toSet();

    expect(
      indexes,
      containsAll(<String>[
        'idx_users_full_name',
        'idx_users_birth_date',
        'idx_users_birth_year',
        'idx_users_role',
        'idx_records_patient_created',
        'idx_records_examiner_created',
        'idx_records_next_checkup',
        'idx_prescriptions_patient',
        'idx_prescriptions_record',
        'idx_prescriptions_start_date',
        'idx_notifications_user_schedule',
        'idx_notifications_user_status',
        'idx_notifications_type',
        'idx_medicine_stocks_name',
        'idx_doctor_schedules_date',
        'idx_doctor_schedules_doctor_date',
      ]),
    );

    Future<List<String>> indexColumns(String indexName) async {
      final rows =
          (await db.rawQuery("PRAGMA index_info('$indexName')")).toList()
            ..sort((a, b) => (a['seqno'] as int).compareTo(b['seqno'] as int));
      return rows.map((row) => row['name'] as String).toList();
    }

    expect(await indexColumns('idx_users_full_name'), <String>['full_name']);
    expect(await indexColumns('idx_records_patient_created'), <String>[
      'patient_id',
      'created_at',
    ]);
    expect(await indexColumns('idx_notifications_user_status'), <String>[
      'user_id',
      'is_completed',
      'scheduled_time',
    ]);

    final recordFks = await db.rawQuery(
      'PRAGMA foreign_key_list(medical_records)',
    );
    final fkTargets = <String, String>{
      for (final row in recordFks)
        row['from'] as String: row['table'] as String,
    };
    expect(fkTargets['patient_id'], 'users');
    expect(fkTargets['examiner_id'], 'users');
    for (final row in recordFks) {
      expect(row['on_delete'], 'RESTRICT');
      expect(row['on_update'], 'RESTRICT');
    }

    final prescriptionFks = await db.rawQuery(
      'PRAGMA foreign_key_list(prescriptions)',
    );
    expect(
      prescriptionFks.map((row) => row['table'] as String).toSet(),
      <String>{'medical_records', 'users'},
    );

    final notificationFks = await db.rawQuery(
      'PRAGMA foreign_key_list(notifications)',
    );
    expect(
      notificationFks.map((row) => row['table'] as String).toSet(),
      <String>{'users', 'prescriptions', 'medical_records'},
    );
  });

  test(
    'PRAGMA foreign_keys aktif dan insert dengan FK invalid ditolak',
    () async {
      final pragma = await db.rawQuery('PRAGMA foreign_keys');
      expect(pragma.single['foreign_keys'], 1);

      await expectLater(
        db.insert(
          'medical_records',
          _recordRow(patientId: 'patient-tidak-ada'),
        ),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        db.insert(
          'medical_records',
          _recordRow(examinerId: 'examiner-tidak-ada'),
        ),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        db.insert('notifications', <String, Object?>{
          'id': 'notif-1',
          'user_id': 'user-tidak-ada',
          'type': 'medication',
          'title': 'Reminder demo',
          'body': 'Isi demo',
          'scheduled_time': _createdAt,
          'created_at': _createdAt,
        }),
        throwsA(isA<DatabaseException>()),
      );

      expect(await db.query('medical_records'), isEmpty);
      expect(await db.query('notifications'), isEmpty);
    },
  );

  test(
    'foreign key RESTRICT menolak hapus user yang masih direferensikan',
    () async {
      await seedParentUsers(db);
      await db.insert('medical_records', _recordRow());

      await expectLater(
        db.delete(
          'users',
          where: 'id = ?',
          whereArgs: <Object?>['demo-patient-001'],
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        await db.query(
          'users',
          where: 'id = ?',
          whereArgs: <Object?>['demo-patient-001'],
        ),
        hasLength(1),
      );
    },
  );

  test('tutup lalu buka kembali database mempertahankan data', () async {
    await seedParentUsers(db);
    await db.insert('medical_records', _recordRow());
    await db.insert('app_settings', <String, Object?>{
      'setting_key': 'active_user_id',
      'setting_value': 'demo-patient-001',
      'updated_at': _createdAt,
    });

    await appDatabase.close();
    expect(File(dbPath).existsSync(), isTrue);

    final reopened = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    addTearDown(reopened.close);
    final reopenedDb = await reopened.open();

    expect(await reopenedDb.getVersion(), DatabaseSchema.version);
    final pragma = await reopenedDb.rawQuery('PRAGMA foreign_keys');
    expect(pragma.single['foreign_keys'], 1);

    final users = await reopenedDb.query(
      'users',
      where: 'id = ?',
      whereArgs: <Object?>['demo-patient-001'],
    );
    expect(users, hasLength(1));
    expect(users.single['full_name'], 'Maria da Costa Demo');

    final records = await reopenedDb.query('medical_records');
    expect(records, hasLength(1));
    expect(records.single['patient_id'], 'demo-patient-001');

    final settings = await reopenedDb.query('app_settings');
    expect(settings, hasLength(1));
    expect(settings.single['setting_value'], 'demo-patient-001');
  });

  test('transaksi rollback saat error dan commit saat sukses', () async {
    final repository = _TestRepository(appDatabase);

    await expectLater(
      repository.transaction((txn) async {
        await txn.insert(
          'users',
          _userRow(id: 'rollback-user-001', role: 'patient'),
        );
        throw StateError('gagal di tengah transaksi');
      }),
      throwsA(isA<StateError>()),
    );
    expect(
      await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>['rollback-user-001'],
      ),
      isEmpty,
    );

    await expectLater(
      repository.transaction((txn) async {
        await seedParentUsers(txn);
        await txn.insert('medical_records', _recordRow(systolic: 0));
      }),
      throwsA(isA<DatabaseException>()),
    );
    expect(await db.query('users'), isEmpty);
    expect(await db.query('medical_records'), isEmpty);

    await repository.transaction((txn) async {
      await seedParentUsers(txn);
      await txn.insert('medical_records', _recordRow());
    });
    expect(await db.query('users'), hasLength(2));
    expect(await db.query('medical_records'), hasLength(1));
  });

  test('constraint CHECK penting menolak data invalid', () async {
    await expectLater(
      db.insert('users', _userRow(role: 'superadmin')),
      throwsA(isA<DatabaseException>()),
    );
    await db.insert('users', _userRow(id: 'user-admin-valid', role: 'admin'));
    expect(
      await db.query(
        'users',
        where: 'id = ?',
        whereArgs: <Object?>['user-admin-valid'],
      ),
      hasLength(1),
    );
    await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: <Object?>['user-admin-valid'],
    );
    await expectLater(
      db.insert('users', _userRow(gender: 'invalid')),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      db.insert('users', _userRow(isDemo: 2)),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      db.insert('users', _userRow(id: 'user-bad-year', birthYear: 1899)),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      db.insert('users', _userRow(id: 'user-bad-date', birthDate: '1998-4-1')),
      throwsA(isA<DatabaseException>()),
    );

    await seedParentUsers(db);

    await expectLater(
      db.insert(
        'medical_records',
        _recordRow(patientId: 'demo-patient-001', systolic: 0),
      ),
      throwsA(isA<DatabaseException>()),
    );

    await db.insert('medical_records', _recordRow());
    await expectLater(
      db.insert('prescriptions', _prescriptionRow(frequency: 0)),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      db.insert('prescriptions', _prescriptionRow(duration: 0)),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      db.insert('prescriptions', _prescriptionRow(frequency: -1)),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      db.insert('notifications', <String, Object?>{
        'id': 'notif-invalid-type',
        'user_id': 'demo-patient-001',
        'type': 'unknown',
        'title': 'Reminder demo',
        'body': 'Isi demo',
        'scheduled_time': _createdAt,
        'created_at': _createdAt,
      }),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      db.insert('notifications', <String, Object?>{
        'id': 'notif-invalid-completed',
        'user_id': 'demo-patient-001',
        'type': 'medication',
        'title': 'Reminder demo',
        'body': 'Isi demo',
        'scheduled_time': _createdAt,
        'is_completed': 2,
        'created_at': _createdAt,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
}
