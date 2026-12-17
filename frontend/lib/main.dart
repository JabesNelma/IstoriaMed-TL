import 'package:flutter/material.dart';

import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/core/config/app_config.dart';
import 'package:istoriamed_tl/data/api/api_client.dart';
import 'package:istoriamed_tl/data/api/token_store.dart';
import 'package:istoriamed_tl/data/auth/auth_controller.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/sync/sync_controller.dart';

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

  AuthController? authController;
  SyncController? syncController;
  if (!AppConfig.demoMode) {
    final tokenStore = SecureTokenStore();
    final api = ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      tokenStore: tokenStore,
    );
    authController = AuthController(
      api: api,
      database: database,
      activeAccountController: controller,
    );
    syncController = SyncController(database: database, api: api);
  }

  runApp(
    IstoriaMedApp(
      activeAccountController: controller,
      localeController: localeController,
      authController: authController,
      syncController: syncController,
      showRoleSelectionOnStart: AppConfig.demoMode,
    ),
  );
}
