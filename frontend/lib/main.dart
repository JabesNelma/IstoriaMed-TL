import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  final controller = ActiveAccountController(database: database);
  final localeController = LocaleController(
    settingsRepository: AppSettingsRepository(database),
  );
  await controller.load();
  try {
    await localeController.load();
  } catch (_) {
    // Locale bersifat non-kritis; kegagalan database tetap ditampilkan sebagai
    // error state yang ramah oleh ActiveAccountController.
  }
  runApp(
    IstoriaMedApp(
      activeAccountController: controller,
      localeController: localeController,
    ),
  );
}
