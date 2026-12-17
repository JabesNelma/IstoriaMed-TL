import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/database_schema.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/features/examination/mock_biometric_identifier.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_biometric_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('mock biometric memilih pasien demo yang telah dipetakan', () async {
    const identifier = MockBiometricIdentifier();
    final patient = await identifier.identifyMappedDemoPatient(appDatabase);

    expect(patient, isNotNull);
    expect(patient!.id, DemoFixtures.patient1Id);
    expect(patient.role.dbValue, 'patient');
    expect(patient.isDemo, isTrue);
    expect(patient.fingerprintToken, MockBiometricIdentifier.defaultDemoToken);
  });

  test('token tidak dikenal tidak menghasilkan pasien', () async {
    const identifier = MockBiometricIdentifier(demoToken: 'token-tidak-ada');
    final patient = await identifier.identifyMappedDemoPatient(appDatabase);
    expect(patient, isNull);
  });

  test(
    'schema dan database tidak menyimpan gambar atau template sidik jari',
    () async {
      final db = await appDatabase.open();
      final tables = await db.query(
        'sqlite_master',
        columns: <String>['name'],
        where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
      );

      var foundFingerprintToken = false;
      for (final table in tables) {
        final name = table['name']! as String;
        final columns = await db.rawQuery('PRAGMA table_info($name)');
        for (final column in columns) {
          final columnName = (column['name']! as String).toLowerCase();
          if (columnName == 'fingerprint_token') {
            foundFingerprintToken = true;
          }
          expect(
            columnName,
            isNot(
              anyOf(
                contains('fingerprint_image'),
                contains('fingerprint_template'),
                contains('biometric_image'),
                contains('biometric_template'),
                contains('fingerprint_blob'),
              ),
            ),
            reason:
                'Kolom $name.$columnName tidak boleh menyimpan biometrik mentah',
          );
          expect(
            (column['type']! as String).toUpperCase(),
            isNot(contains('BLOB')),
            reason: 'Kolom $name.$columnName tidak boleh bertipe BLOB',
          );
        }
      }

      expect(foundFingerprintToken, isTrue);
      expect(DatabaseSchema.usersTable, 'users');

      final rows = await db.query(
        DatabaseSchema.usersTable,
        columns: <String>['fingerprint_token'],
        where: 'fingerprint_token IS NOT NULL',
      );
      expect(rows, isNotEmpty);
      for (final row in rows) {
        final token = row['fingerprint_token']! as String;
        expect(token, startsWith('demo-fingerprint-'));
      }
    },
  );
}
