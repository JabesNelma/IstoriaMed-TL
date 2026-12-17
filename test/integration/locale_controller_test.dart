import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_locale_');
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 8, 0),
    );
    await appDatabase.open();
  });

  tearDown(() async {
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('locale default tet dan tersimpan setelah restart', () async {
    final settings = AppSettingsRepository(appDatabase);
    final first = LocaleController(settingsRepository: settings);
    addTearDown(first.dispose);

    await first.load();
    expect(first.locale, const Locale('tet'));
    // Seeder fresh install menulis default 'tet' (atau belum ada nilai).
    final initialSetting = await settings.getValue(AppSettingsKeys.locale);
    expect(initialSetting == null || initialSetting == 'tet', isTrue);

    await first.setLocale(const Locale('pt'));
    expect(first.locale, const Locale('pt'));
    expect(await settings.getValue(AppSettingsKeys.locale), 'pt');

    await first.setLocale(const Locale('id'));
    expect(await settings.getValue(AppSettingsKeys.locale), 'id');

    final restarted = LocaleController(settingsRepository: settings);
    addTearDown(restarted.dispose);
    await restarted.load();
    expect(restarted.locale, const Locale('id'));
  });

  test('locale tidak dikenal jatuh kembali ke tet saat load', () async {
    final settings = AppSettingsRepository(appDatabase);
    await settings.setValue(AppSettingsKeys.locale, 'fr');
    final controller = LocaleController(settingsRepository: settings);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.locale, const Locale('tet'));
  });
}
