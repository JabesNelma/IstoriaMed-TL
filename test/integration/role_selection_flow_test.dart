import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
      'istoriamed_tl_role_selection_flow_',
    );
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: dbPath,
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    await appDatabase.open();
    controller = ActiveAccountController(database: appDatabase);
    await controller.load();
  });

  tearDown(() async {
    controller.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'alur pemilihan role memakai akun dummy tanpa mengubah role akun',
    () async {
      final userRepository = UserRepository(appDatabase);
      final before = await userRepository.findAll();
      final rolesBefore = <String, UserRole>{
        for (final user in before) user.id: user.role,
      };

      const expectedAccounts = <UserRole, String>{
        UserRole.patient: DemoSeedData.patient1Id,
        UserRole.doctor: DemoSeedData.doctorId,
        UserRole.nurse: DemoSeedData.nurseId,
        UserRole.midwife: DemoSeedData.midwifeId,
      };

      final settings = AppSettingsRepository(appDatabase);
      for (final entry in expectedAccounts.entries) {
        await controller.switchToRole(entry.key);
        expect(controller.role, entry.key);
        expect(controller.activeUserId, entry.value);
        expect(await settings.getActiveUserId(), entry.value);
      }

      final after = await userRepository.findAll();
      expect(after.length, before.length);
      for (final user in after) {
        expect(user.role, rolesBefore[user.id], reason: user.id);
      }
      expect(
        (await userRepository.requireById(DemoSeedData.patient1Id)).role,
        UserRole.patient,
      );

      // Pilihan role terakhir persisten setelah controller dimuat ulang.
      final reopened = ActiveAccountController(database: appDatabase);
      addTearDown(reopened.dispose);
      await reopened.load();
      expect(reopened.role, UserRole.midwife);
      expect(reopened.activeUserId, DemoSeedData.midwifeId);
    },
  );
}
