import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/shell/patient_shell.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';

class IstoriaMedApp extends StatelessWidget {
  const IstoriaMedApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.activeAccountController,
  });

  final ThemeMode themeMode;

  /// Controller akun aktif. Bila `null`, aplikasi tetap dapat dirender untuk
  /// test shell; fitur yang membutuhkan akun aktif menampilkan state kosong.
  final ActiveAccountController? activeAccountController;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const PatientShell(),
    );
    final controller = activeAccountController;
    if (controller == null) {
      return app;
    }
    return ActiveAccountScope(controller: controller, child: app);
  }
}
