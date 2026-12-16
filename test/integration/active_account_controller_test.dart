import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/core/policy/role_policy.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_active_test_',
    );
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => DateTime(2026, 12, 17, 8, 0),
    );
    await appDatabase.open();
    controller = ActiveAccountController(database: appDatabase);
  });

  tearDown(() async {
    controller.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('load memuat akun default pasien demo', () async {
    await controller.load();
    expect(controller.error, isNull);
    expect(controller.isLoading, isFalse);
    expect(controller.activeUserId, AppConstants.defaultActiveUserId);
    expect(controller.role, UserRole.patient);
    expect(controller.can(AppCapability.viewOwnProfile), isTrue);
    expect(controller.can(AppCapability.searchPatients), isFalse);
    expect(controller.can(AppCapability.createExamination), isFalse);
  });

  test('switchToRole mengganti akun dummy bukan mengubah role akun', () async {
    await controller.load();
    final userRepository = UserRepository(appDatabase);
    final usersBefore = await userRepository.findAll();

    await controller.switchToRole(UserRole.doctor);
    expect(controller.activeUserId, DemoSeedData.doctorId);
    expect(controller.role, UserRole.doctor);
    expect(controller.can(AppCapability.editSoapAssessment), isTrue);
    expect(controller.can(AppCapability.prescribeMedication), isTrue);

    final originalPatient = await userRepository.requireById(
      DemoSeedData.patient1Id,
    );
    expect(originalPatient.role, UserRole.patient);
    expect((await userRepository.findAll()).length, usersBefore.length);

    await controller.switchToRole(UserRole.nurse);
    expect(controller.activeUserId, DemoSeedData.nurseId);
    expect(controller.role, UserRole.nurse);
    expect(controller.can(AppCapability.editSoapObjective), isTrue);
    expect(controller.can(AppCapability.editSoapAssessment), isFalse);
    expect(controller.can(AppCapability.prescribeMedication), isFalse);

    await controller.switchToRole(UserRole.midwife);
    expect(controller.activeUserId, DemoSeedData.midwifeId);
    expect(controller.role, UserRole.midwife);

    final settings = AppSettingsRepository(appDatabase);
    expect(await settings.getActiveUserId(), DemoSeedData.midwifeId);
  });

  test('akun aktif persisten setelah controller baru memuat ulang', () async {
    await controller.load();
    await controller.setActiveUser(DemoSeedData.patient2Id);
    expect(controller.activeUserId, DemoSeedData.patient2Id);

    final second = ActiveAccountController(database: appDatabase);
    addTearDown(second.dispose);
    await second.load();
    expect(second.activeUserId, DemoSeedData.patient2Id);
    expect(second.activeUser!.fullName, 'Domingos Freitas Demo');
  });

  test('setActiveUser menolak id yang tidak ada', () async {
    await expectLater(
      controller.setActiveUser('tidak-ada'),
      throwsA(isA<ArgumentError>()),
    );
    expect(controller.activeUser, isNull);
  });
}
