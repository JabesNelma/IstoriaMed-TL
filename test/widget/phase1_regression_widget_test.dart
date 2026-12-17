import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Regression UI fase 1: cold start aplikasi, pergantian locale/role tanpa
/// restart, lalu simulasi force close dan buka ulang dari database yang sama.
void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_phase1_widget_',
    );
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
  });

  tearDown(() async {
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

  Future<AppDatabase> launchData(
    WidgetTester tester, {
    bool seedFixtures = true,
  }) async {
    final database = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: dbPath,
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    await tester.runAsync(() async {
      final db = await database.open();
      if (seedFixtures) {
        await DemoFixtures.seedLegacyDemoData(
          db,
          now: DateTime(2026, 12, 17, 9),
        );
      }
    });
    return database;
  }

  testWidgets('cold start, ganti bahasa dan role, lalu force close/reopen '
      'mempertahankan akun aktif dan locale', (tester) async {
    var database = await launchData(tester);
    var account = ActiveAccountController(database: database);
    var locale = LocaleController(
      settingsRepository: AppSettingsRepository(database),
    );
    await tester.runAsync(account.load);
    await tester.runAsync(locale.load);

    await tester.pumpWidget(
      IstoriaMedApp(
        key: const ValueKey<String>('launch-1'),
        activeAccountController: account,
        localeController: locale,
        showRoleSelectionOnStart: false,
      ),
    );
    await settle(tester);

    // Cold start pertama: akun pasien default, locale Tetum, tanpa tombol +.
    expect(account.activeUserId, DemoFixtures.patient1Id);
    expect(locale.locale, const Locale('tet'));
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Uma'),
      ),
      findsOneWidget,
    );

    // Buka tab Profil, ubah bahasa ke Indonesia.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Perfil'),
      ),
    );
    await settle(tester);

    final settingsButton = find.byKey(
      const ValueKey<String>('profile-settings-button'),
    );
    await tester.ensureVisible(settingsButton);
    await tester.pumpAndSettle();
    await tester.tap(settingsButton);
    await settle(tester);
    expect(
      find.byKey(const ValueKey<String>('settings-language-card')),
      findsOneWidget,
    );

    final languageOption = find.byKey(
      const ValueKey<String>('language-option-id'),
    );
    await tester.ensureVisible(languageOption);
    await tester.pumpAndSettle();
    await tester.tap(languageOption);
    await settle(tester);

    expect(locale.locale, const Locale('id'));
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Beranda'),
      ),
      findsOneWidget,
    );

    // Ganti role ke dokter lewat dialog Switch Role demo.
    final roleButton = find.byKey(
      const ValueKey<String>('profile-role-switcher-button'),
    );
    await tester.ensureVisible(roleButton);
    await tester.pumpAndSettle();
    await tester.tap(roleButton);
    await settle(tester);
    expect(find.textContaining('SIMULASI'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('role-option-doctor')));
    await settle(tester);

    expect(account.role, UserRole.doctor);
    expect(account.activeUserId, DemoFixtures.doctorId);
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('medical-nav-profile')),
      findsOneWidget,
    );

    // Simulasi force close: lepas widget, controller, dan koneksi database.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      locale.dispose();
      account.dispose();
      await database.close();
    });

    // Cold start ulang dari file database yang sama.
    final reopenedDatabase = await launchData(tester, seedFixtures: false);
    addTearDown(() async {
      if (reopenedDatabase.isOpen) {
        await reopenedDatabase.close();
      }
    });
    final reopenedAccount = ActiveAccountController(database: reopenedDatabase);
    addTearDown(reopenedAccount.dispose);
    final reopenedLocale = LocaleController(
      settingsRepository: AppSettingsRepository(reopenedDatabase),
    );
    addTearDown(reopenedLocale.dispose);
    await tester.runAsync(reopenedAccount.load);
    await tester.runAsync(reopenedLocale.load);

    await tester.pumpWidget(
      IstoriaMedApp(
        key: const ValueKey<String>('launch-2'),
        activeAccountController: reopenedAccount,
        localeController: reopenedLocale,
        showRoleSelectionOnStart: false,
      ),
    );
    await settle(tester);

    expect(reopenedLocale.locale, const Locale('id'));
    expect(reopenedAccount.role, UserRole.doctor);
    expect(reopenedAccount.activeUserId, DemoFixtures.doctorId);
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsOneWidget,
    );

    // Profil akun dokter tetap tampil setelah reopen.
    await tester.tap(find.byKey(const ValueKey<String>('medical-nav-profile')));
    await settle(tester);
    expect(find.text(DemoFixtures.doctorName), findsWidgets);
    expect(find.text('Maria da Costa Demo'), findsNothing);

    // Akun pasien seed tidak berubah menjadi dokter.
    final originalPatient = await tester.runAsync(
      () =>
          UserRepository(reopenedDatabase).requireById(DemoFixtures.patient1Id),
    );
    expect(originalPatient?.role, UserRole.patient);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
