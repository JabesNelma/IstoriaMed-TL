import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late UserRepository userRepository;
  final fixedClock = DateTime.utc(2026, 12, 17, 9, 0);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_registration_repo_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => fixedClock,
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    userRepository = UserRepository(appDatabase, clock: () => fixedClock);
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'registerPatient menyimpan pasien tanpa telepon dengan role patient',
    () async {
      final patient = await userRepository.registerPatient(
        fullName: '  Ana Soares Demo  ',
        birthDate: DateTime(2001, 3, 4),
        gender: Gender.female,
        municipality: 'Dili',
      );

      expect(patient.fullName, 'Ana Soares Demo');
      expect(patient.role, UserRole.patient);
      expect(patient.phone, isNull);
      expect(patient.birthDate, DateTime(2001, 3, 4));
      expect(patient.birthYear, 2001);
      expect(patient.isDemo, isFalse);
      expect(patient.createdAt, fixedClock);

      final stored = await userRepository.requireById(patient.id);
      expect(stored.fullName, 'Ana Soares Demo');
      expect(stored.role, UserRole.patient);
      expect(stored.phone, isNull);
      expect(patient.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
    },
  );

  test(
    'registerPatient menerima tahun lahir saja dan telepon opsional',
    () async {
      final patient = await userRepository.registerPatient(
        fullName: 'Domingos Baru Demo',
        birthYear: 1980,
        phone: '+670 7000 0000',
      );

      expect(patient.birthDate, isNull);
      expect(patient.birthYear, 1980);
      expect(patient.phone, '+670 7000 0000');
      expect(patient.role, UserRole.patient);
    },
  );

  test('registerPatient menolak nama kosong', () async {
    expect(
      () => userRepository.registerPatient(fullName: '   '),
      throwsArgumentError,
    );
  });

  test('findPotentialDuplicates mencocokkan nama dan tanggal lahir', () async {
    final byNameAndDate = await userRepository.findPotentialDuplicates(
      fullName: 'maria da costa demo',
      birthDate: DateTime(1998, 4, 12),
    );
    expect(byNameAndDate.map((u) => u.id), <String>[DemoFixtures.patient1Id]);

    final byNameAndYear = await userRepository.findPotentialDuplicates(
      fullName: '  MARIA DA COSTA DEMO ',
      birthYear: 1998,
    );
    expect(byNameAndYear.map((u) => u.id), <String>[DemoFixtures.patient1Id]);

    final differentDate = await userRepository.findPotentialDuplicates(
      fullName: 'Maria da Costa Demo',
      birthDate: DateTime(1998, 4, 13),
    );
    expect(differentDate, isEmpty);

    final differentName = await userRepository.findPotentialDuplicates(
      fullName: 'Rui Barreto Demo',
      birthDate: DateTime(1998, 4, 12),
    );
    expect(differentName, isEmpty);

    final emptyName = await userRepository.findPotentialDuplicates(
      fullName: '   ',
      birthDate: DateTime(1998, 4, 12),
    );
    expect(emptyName, isEmpty);
  });
}
