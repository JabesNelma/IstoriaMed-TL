import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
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
      'istoriamed_tl_settings_widget_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    await appDatabase.open();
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
    await tester.pump();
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

  Future<void> openSettings(WidgetTester tester) async {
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
  }

  testWidgets('ikon gerigi di Profil membuka halaman Pengaturan dan bahasa '
      'berpindah instan serta tersimpan', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);

    expect(find.byKey(const ValueKey<String>('settings-page')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('settings-language-card')),
      findsOneWidget,
    );
    expect(find.text('Konfigurasaun'), findsWidgets);
    for (final code in ['tet', 'pt', 'id']) {
      expect(
        find.byKey(ValueKey<String>('language-option-$code')),
        findsOneWidget,
        reason: code,
      );
    }

    await tester.tap(find.byKey(const ValueKey<String>('language-option-pt')));
    await settle(tester);

    expect(localeController.locale, const Locale('pt'));
    expect(find.text('Definições'), findsWidgets);
    expect(
      await AppSettingsRepository(appDatabase).getValue(AppSettingsKeys.locale),
      'pt',
    );

    await tester.tap(find.byKey(const ValueKey<String>('language-option-id')));
    await settle(tester);

    expect(localeController.locale, const Locale('id'));
    expect(find.text('Pengaturan'), findsWidgets);
    expect(
      await AppSettingsRepository(appDatabase).getValue(AppSettingsKeys.locale),
      'id',
    );

    // Controller baru memuat locale tersimpan (simulasi restart).
    final restarted = LocaleController(
      settingsRepository: AppSettingsRepository(appDatabase),
    );
    addTearDown(restarted.dispose);
    await tester.runAsync(restarted.load);
    expect(restarted.locale, const Locale('id'));
  });

  testWidgets('judul Pengaturan terlokalisasi di ketiga locale', (
    tester,
  ) async {
    await pumpApp(tester);
    await openSettings(tester);

    for (final entry in <String, String>{
      'tet': 'Konfigurasaun',
      'pt': 'Definições',
      'id': 'Pengaturan',
    }.entries) {
      await tester.tap(
        find.byKey(ValueKey<String>('language-option-${entry.key}')),
      );
      await settle(tester);
      expect(find.text(entry.value), findsWidgets, reason: entry.key);
      expect(
        AppLocalizations.supportedLocales
            .map((locale) => locale.languageCode)
            .contains(entry.key),
        isTrue,
      );
    }
  });
}
