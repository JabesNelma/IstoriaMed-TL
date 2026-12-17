import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController accountController;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_role_selection_empty_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    await appDatabase.open();
    accountController = ActiveAccountController(database: appDatabase);
    await accountController.load();
  });

  tearDown(() async {
    accountController.dispose();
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

  testWidgets(
    'memilih pasien saat data pasien kosong menampilkan pesan jelas',
    (tester) async {
      await tester.pumpWidget(
        IstoriaMedApp(
          activeAccountController: accountController,
          localeController: LocaleController(initialLocale: const Locale('id')),
          showRoleSelectionOnStart: true,
        ),
      );
      await settle(tester);

      // Default instalasi baru: admin terpilih karena belum ada pasien.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('role-selection-option-admin')),
          matching: find.byIcon(Icons.radio_button_checked),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('role-selection-option-patient')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('role-selection-continue')),
      );
      await settle(tester);

      expect(
        find.byKey(const ValueKey<String>('role-selection-error')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Belum ada akun untuk role ini. Daftarkan pasien terlebih dahulu '
          'melalui role Admin.',
        ),
        findsOneWidget,
      );
      expect(accountController.role, UserRole.admin);
      expect(
        find.byKey(const ValueKey<String>('role-selection-page')),
        findsOneWidget,
      );
    },
  );
}
