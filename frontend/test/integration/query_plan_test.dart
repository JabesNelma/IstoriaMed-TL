import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late Database db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_query_plan_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    db = await appDatabase.open();
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<String> plan(String sql, List<Object?> args) async {
    final rows = await db.rawQuery('EXPLAIN QUERY PLAN $sql', args);
    return rows.map((row) => row['detail'] as String).join('\n');
  }

  test('pencarian pasien memakai indeks, bukan full table scan', () async {
    final detail = await plan(
      "SELECT * FROM users WHERE role = ? AND "
      "full_name COLLATE NOCASE LIKE ? ESCAPE '\\' "
      'ORDER BY full_name COLLATE NOCASE ASC LIMIT 50',
      <Object?>['patient', '%mar%'],
    );

    expect(detail, contains('USING INDEX'));
    expect(detail, isNot(contains('SCAN users')));

    final detailWithYear = await plan(
      "SELECT * FROM users WHERE role = ? AND "
      "full_name COLLATE NOCASE LIKE ? ESCAPE '\\' AND "
      '(birth_year = ? OR (birth_date IS NOT NULL AND '
      'CAST(substr(birth_date, 1, 4) AS INTEGER) = ?)) '
      'ORDER BY full_name COLLATE NOCASE ASC LIMIT 50',
      <Object?>['patient', '%mar%', 1998, 1998],
    );
    expect(detailWithYear, contains('USING INDEX'));
    expect(detailWithYear, isNot(contains('SCAN users')));
  });

  test(
    'timeline pemeriksaan memakai indeks dan tanpa temp B-tree tambahan',
    () async {
      final patientDetail = await plan(
        'SELECT * FROM medical_records WHERE patient_id = ? '
        'ORDER BY created_at DESC',
        <Object?>['demo-patient-001'],
      );
      expect(patientDetail, contains('idx_records_patient_created'));
      expect(patientDetail, contains('USING INDEX'));
      expect(patientDetail, isNot(contains('TEMP B-TREE')));

      final examinerDetail = await plan(
        'SELECT * FROM medical_records WHERE examiner_id = ? '
        'ORDER BY created_at DESC',
        <Object?>['demo-doctor-001'],
      );
      expect(examinerDetail, contains('idx_records_examiner_created'));
      expect(examinerDetail, contains('USING INDEX'));
      expect(examinerDetail, isNot(contains('TEMP B-TREE')));
    },
  );

  test('daftar notifikasi memakai indeks jadwal pengguna', () async {
    final detail = await plan(
      'SELECT * FROM notifications WHERE user_id = ? '
      'ORDER BY scheduled_time ASC, id ASC',
      <Object?>['demo-patient-001'],
    );
    expect(detail, contains('idx_notifications_user_schedule'));
    expect(detail, contains('USING INDEX'));
    expect(detail, isNot(contains('SCAN notifications')));
  });
}
