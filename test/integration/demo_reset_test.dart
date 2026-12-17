import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/user.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/demo_reset_service.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _fixedTime = DateTime(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_demo_reset_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => _fixedTime,
    );
    await appDatabase.open();
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'reset demo menghapus data lokal dan mengembalikan seed, akun, locale',
    () async {
      final users = UserRepository(appDatabase, clock: () => _fixedTime);
      final notifications = NotificationRepository(
        appDatabase,
        clock: () => _fixedTime,
      );
      final settings = AppSettingsRepository(
        appDatabase,
        clock: () => _fixedTime,
      );
      final account = ActiveAccountController(database: appDatabase);
      final locale = LocaleController(settingsRepository: settings);
      addTearDown(account.dispose);
      addTearDown(locale.dispose);

      await account.load();
      await locale.load();

      final timestamp = _fixedTime.toUtc();
      await users.insert(
        User(
          id: 'local-patient-001',
          fullName: 'Pasien Lokal Sementara',
          birthYear: 1990,
          role: UserRole.patient,
          isDemo: false,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
      final pending = (await notifications.listIncompleteByUser(
        DemoSeedData.patient1Id,
      )).first;
      await notifications.markCompleted(pending.id);
      await account.switchToRole(UserRole.doctor);
      await locale.setLocale(const Locale('id'));

      expect(await users.findById('local-patient-001'), isNotNull);
      expect(account.role, UserRole.doctor);
      expect(locale.locale, const Locale('id'));

      final service = DemoResetService(appDatabase, clock: () => _fixedTime);
      await service.resetToDemo();

      final allUsers = await users.findAll();
      expect(allUsers, hasLength(6));
      expect(allUsers.every((user) => user.isDemo), isTrue);
      expect(await users.findById('local-patient-001'), isNull);
      expect(appDatabase.isOpen, isTrue);
      final db = await appDatabase.open();
      expect(await db.query('medical_records'), hasLength(3));
      expect(await db.query('prescriptions'), hasLength(2));
      expect(await db.query('notifications'), hasLength(18));

      final resetNotification = await notifications.findById(pending.id);
      expect(resetNotification, isNotNull);
      expect(resetNotification!.isCompleted, isFalse);
      expect(resetNotification.completedAt, isNull);

      expect(
        await settings.getActiveUserId(),
        AppConstants.defaultActiveUserId,
      );
      expect(
        await settings.getValue(AppSettingsKeys.locale),
        LocaleController.defaultLocale.languageCode,
      );

      await account.load();
      await locale.load();
      expect(account.activeUserId, DemoSeedData.patient1Id);
      expect(account.role, UserRole.patient);
      expect(locale.locale, LocaleController.defaultLocale);

      // Reset berulang tetap idempotent dan tidak menggandakan seed.
      await service.resetToDemo();
      expect(await users.findAll(), hasLength(6));
      expect(await db.query('notifications'), hasLength(18));
    },
  );
}
