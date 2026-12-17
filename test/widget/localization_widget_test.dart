import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/l10n/generated/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController accountController;
  late LocaleController localeController;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_localization_widget_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    accountController = ActiveAccountController(database: appDatabase);
    await accountController.load();
    localeController = LocaleController(
      settingsRepository: AppSettingsRepository(appDatabase),
    );
    await localeController.load();
  });

  tearDown(() async {
    accountController.dispose();
    localeController.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: accountController,
        showRoleSelectionOnStart: false,
        localeController: localeController,
      ),
    );
    await settle(tester);
  }

  Future<void> tapLanguage(WidgetTester tester, String code) async {
    final finder = find.byKey(ValueKey<String>('language-option-$code'));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder navLabel(String text) {
    return find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(text),
    );
  }

  testWidgets('default locale tet tampil pada instalasi baru', (tester) async {
    expect(localeController.locale, const Locale('tet'));
    await pumpApp(tester);

    expect(navLabel('Uma'), findsOneWidget);
    expect(navLabel('Istória'), findsOneWidget);
    expect(navLabel('Notifikasaun'), findsOneWidget);
    expect(navLabel('Perfil'), findsOneWidget);
    expect(find.text('Uma'), findsOneWidget);
    expect(find.text('Karta Identidade Emerjénsia'), findsOneWidget);
  });

  testWidgets(
    'tiga bahasa dapat dipilih tanpa restart, format tanggal berubah, '
    'data pengguna tidak diterjemahkan',
    (tester) async {
      await pumpApp(tester);

      await tester.tap(navLabel('Perfil'));
      await settle(tester);

      // Pemilih bahasa dipindahkan ke halaman Pengaturan.
      expect(
        find.byKey(const ValueKey<String>('profile-language-card')),
        findsNothing,
      );
      // Nama pasien dan biodata tidak diterjemahkan.
      expect(find.text('Maria da Costa Demo'), findsWidgets);
      expect(find.text('12 Abríl 1998'), findsOneWidget);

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

      await tapLanguage(tester, 'pt');

      expect(localeController.locale, const Locale('pt'));
      // Halaman Pengaturan kini berbahasa Português.
      expect(find.text('Definições'), findsWidgets);
      expect(find.text('Português'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(navLabel('Início'), findsOneWidget);
      expect(navLabel('História'), findsOneWidget);
      expect(navLabel('Notificações'), findsOneWidget);
      expect(navLabel('Perfil'), findsOneWidget);
      expect(find.text('Maria da Costa Demo'), findsWidgets);
      expect(find.text('12 de abril de 1998'), findsOneWidget);

      // Buka kembali Pengaturan untuk mengganti ke Bahasa Indonesia.
      final reopen = find.byKey(
        const ValueKey<String>('profile-settings-button'),
      );
      await tester.ensureVisible(reopen);
      await tester.pumpAndSettle();
      await tester.tap(reopen);
      await settle(tester);
      await tapLanguage(tester, 'id');

      expect(localeController.locale, const Locale('id'));
      expect(find.text('Pengaturan'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(navLabel('Beranda'), findsOneWidget);
      expect(navLabel('Istoria'), findsOneWidget);
      expect(navLabel('Notifikasi'), findsOneWidget);
      expect(navLabel('Profil'), findsOneWidget);
      expect(find.text('Maria da Costa Demo'), findsWidgets);
      expect(find.text('12 April 1998'), findsOneWidget);

      final reopenAgain = find.byKey(
        const ValueKey<String>('profile-settings-button'),
      );
      await tester.ensureVisible(reopenAgain);
      await tester.pumpAndSettle();
      await tester.tap(reopenAgain);
      await settle(tester);
      await tapLanguage(tester, 'tet');

      expect(localeController.locale, const Locale('tet'));
      expect(find.text('Konfigurasaun'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(navLabel('Uma'), findsOneWidget);
      expect(find.text('Maria da Costa Demo'), findsWidgets);
      expect(find.text('12 Abríl 1998'), findsOneWidget);

      // Pilihan terakhir tersimpan di pengaturan lokal (persistensi restart
      // diuji oleh integration test locale_controller_test).
      final settings = AppSettingsRepository(appDatabase);
      expect(await settings.getValue(AppSettingsKeys.locale), 'tet');
    },
  );

  testWidgets('data medis hasil input tidak berubah saat locale diganti', (
    tester,
  ) async {
    await accountController.switchToRole(UserRole.doctor);
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: accountController,
        showRoleSelectionOnStart: false,
        localeController: localeController,
      ),
    );
    await settle(tester);

    // Nama dan data seed tetap persis sama di semua locale.
    await tester.tap(find.byKey(const ValueKey<String>('medical-nav-profile')));
    await settle(tester);
    expect(find.text(DemoFixtures.doctorName), findsWidgets);
    expect(find.text('Maria da Costa Demo'), findsNothing);

    final settingsButton = find.byKey(
      const ValueKey<String>('profile-settings-button'),
    );
    await tester.ensureVisible(settingsButton);
    await tester.pumpAndSettle();
    await tester.tap(settingsButton);
    await settle(tester);

    await tapLanguage(tester, 'id');
    expect(localeController.locale, const Locale('id'));
    expect(lookupAppLocalizations(const Locale('id')).tabHome, 'Beranda');

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text(DemoFixtures.doctorName), findsWidgets);
  });
}
