import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/core/widgets/demo_badge.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/l10n/generated/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController accountController;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_role_selection_widget_',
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

  Future<void> pumpApp(
    WidgetTester tester, {
    Locale locale = const Locale('id'),
    Key? key,
  }) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        key: key,
        activeAccountController: accountController,
        localeController: LocaleController(initialLocale: locale),
        showRoleSelectionOnStart: true,
      ),
    );
    await settle(tester);
  }

  Finder option(UserRole role) {
    return find.byKey(
      ValueKey<String>('role-selection-option-${role.dbValue}'),
    );
  }

  testWidgets('layar pemilihan role demo tampil sebelum shell aplikasi', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);

    expect(
      find.byKey(const ValueKey<String>('role-selection-page')),
      findsOneWidget,
    );
    expect(find.text('Pilih Role Demo'), findsWidgets);
    expect(find.byType(DemoBadge), findsOneWidget);
    expect(find.text('DEMO / SIMULASI'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('role-selection-continue')),
      findsOne,
    );
    for (final role in UserRole.values) {
      expect(option(role), findsOneWidget, reason: role.dbValue);
    }
    // Default: pasien terpilih dan shell belum ditampilkan.
    expect(
      find.descendant(
        of: option(UserRole.patient),
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsNothing,
    );

    // Label aksesibilitas untuk opsi role tersedia.
    expect(
      find.bySemanticsLabel(RegExp('Pasien: Fitur pasien')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Dokter: Tenaga medis')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('memilih dokter lalu lanjut membuka shell tenaga medis', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(option(UserRole.doctor));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: option(UserRole.doctor),
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('role-selection-continue')),
    );
    await settle(tester);

    expect(
      find.byKey(const ValueKey<String>('role-selection-page')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('medical-nav-profile')),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(accountController.role, UserRole.doctor);
    expect(accountController.activeUserId, DemoFixtures.doctorId);

    final patient = await tester.runAsync(
      () => UserRepository(appDatabase).requireById(DemoFixtures.patient1Id),
    );
    expect(patient?.role, UserRole.patient);
  });

  testWidgets('memilih admin membuka shell admin tanpa tombol +', (
    tester,
  ) async {
    await pumpApp(tester);

    final adminOption = option(UserRole.admin);
    await tester.ensureVisible(adminOption);
    await tester.pumpAndSettle();
    await tester.tap(adminOption);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('role-selection-continue')),
    );
    await settle(tester);

    expect(accountController.role, UserRole.admin);
    expect(accountController.activeUserId, DemoFixtures.adminId);
    expect(
      find.byKey(const ValueKey<String>('admin-overview-page')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsNothing,
    );
    expect(find.byIcon(Icons.add), findsNothing);
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Operasional'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('memilih pasien membuka empat tab tanpa tombol +', (
    tester,
  ) async {
    await accountController.switchToRole(UserRole.doctor);
    await pumpApp(tester);

    // Role aktif saat ini (dokter) menjadi pilihan awal, lalu pilih ulang
    // pasien dari layar pemilihan role.
    expect(
      find.descendant(
        of: option(UserRole.doctor),
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );

    await tester.tap(option(UserRole.patient));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('role-selection-continue')),
    );
    await settle(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['Beranda', 'Istoria', 'Notifikasi', 'Profil']) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsNothing,
    );
    expect(find.byIcon(Icons.add), findsNothing);
    expect(accountController.role, UserRole.patient);
    expect(accountController.activeUserId, DemoFixtures.patient1Id);
  });

  testWidgets('layar pemilihan role tidak overflow di layar kecil', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        IstoriaMedApp(
          key: UniqueKey(),
          themeMode: themeMode,
          activeAccountController: accountController,
          localeController: LocaleController(initialLocale: const Locale('id')),
          showRoleSelectionOnStart: true,
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull, reason: themeMode.name);
      expect(
        find.byKey(const ValueKey<String>('role-selection-continue')),
        findsOneWidget,
      );
    }
  });

  testWidgets('teks layar pemilihan role tersedia di semua locale', (
    tester,
  ) async {
    for (final locale in LocaleController.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      await pumpApp(tester, locale: locale, key: UniqueKey());

      expect(
        find.text(l10n.roleSelectionTitle),
        findsWidgets,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleSelectionDemoLabel),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleSelectionSubtitle),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleSelectionDemoNote),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleSelectionContinue),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.rolePatient),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleDoctor),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleNurse),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleMidwife),
        findsOneWidget,
        reason: locale.languageCode,
      );
      expect(
        find.text(l10n.roleAdmin),
        findsOneWidget,
        reason: locale.languageCode,
      );
    }
  });
}
