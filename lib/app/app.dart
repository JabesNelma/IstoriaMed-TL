import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/shell/patient_shell.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';

class IstoriaMedApp extends StatelessWidget {
  const IstoriaMedApp({super.key, this.themeMode = ThemeMode.system});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const PatientShell(),
    );
  }
}
