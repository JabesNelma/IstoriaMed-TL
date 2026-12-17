import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  final controller = ActiveAccountController(database: database);
  await controller.load();
  runApp(IstoriaMedApp(activeAccountController: controller));
}
