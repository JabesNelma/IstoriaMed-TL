import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/user.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/profile/profile_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController account;
  late LocaleController locale;

  final fixedTime = DateTime(2026, 12, 17, 9, 0);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_demo_reset_widget_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => fixedTime,
    );
    await appDatabase.open();
    account = ActiveAccountController(database: appDatabase);
    locale = LocaleController(
      settingsRepository: AppSettingsRepository(appDatabase),
    );
    await account.load();
    await locale.load();
  });

  tearDown(() async {
    account.dispose();
    locale.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> seedLocalPatient() async {
    final timestamp = fixedTime.toUtc();
    await UserRepository(appDatabase, clock: () => fixedTime).insert(
      User(
        id: 'local-patient-widget',
        fullName: 'Pasien Lokal Widget',
        birthYear: 1991,
        role: UserRole.patient,
        isDemo: false,
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    );
  }

  testWidgets('reset tersembunyi saat showRoleSwitcher false', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: const Scaffold(body: ProfilePage(showRoleSwitcher: false)),
      ),
    );
    await settle(tester);
    expect(
      find.byKey(const ValueKey<String>('profile-demo-reset-button')),
      findsNothing,
    );
  });

  testWidgets('reset demo memerlukan konfirmasi dan mengembalikan seed', (
    tester,
  ) async {
    await seedLocalPatient();
    await locale.setLocale(const Locale('id'));
    await account.switchToRole(UserRole.doctor);

    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: account,
        localeController: locale,
        showRoleSelectionOnStart: false,
      ),
    );
    await settle(tester);

    await tester.tap(find.byKey(const ValueKey<String>('medical-nav-profile')));
    await settle(tester);

    final resetButton = find.byKey(
      const ValueKey<String>('profile-demo-reset-button'),
    );
    await tester.ensureVisible(resetButton);
    await tester.pumpAndSettle();
    await tester.tap(resetButton);
    await settle(tester);

    expect(find.byKey(const ValueKey<String>('demo-reset-dialog')), findsOne);
    await tester.tap(find.byKey(const ValueKey<String>('demo-reset-cancel')));
    await settle(tester);

    expect(
      await tester.runAsync(
        () => UserRepository(appDatabase).findById('local-patient-widget'),
      ),
      isNotNull,
    );
    expect(account.role, UserRole.doctor);

    await tester.ensureVisible(resetButton);
    await tester.pumpAndSettle();
    await tester.tap(resetButton);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey<String>('demo-reset-confirm')));
    await settle(tester);

    expect(
      await tester.runAsync(
        () => UserRepository(appDatabase).findById('local-patient-widget'),
      ),
      isNull,
    );
    expect(account.activeUserId, DemoSeedData.patient1Id);
    expect(account.role, UserRole.patient);
    expect(locale.locale, LocaleController.defaultLocale);
    expect(find.text('Data demo berhasil direset ke seed fiktif.'), findsOne);
  });
}
