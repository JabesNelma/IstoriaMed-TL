import 'dart:io';

import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/core/utils/demo_qr_payload.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/core/biometric/biometric_service.dart';
import 'package:istoriamed_tl/features/profile/profile_page.dart';
import 'package:path/path.dart' as p;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_biometric_service.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_profile_widget_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime(2026, 12, 17, 9, 0),
    );
    final seedDb = await appDatabase.open();
    await DemoFixtures.seedLegacyDemoData(seedDb);
    controller = ActiveAccountController(database: appDatabase);
    await controller.load();
  });

  tearDown(() async {
    controller.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> pumpProfile(
    WidgetTester tester, {
    bool showRoleSwitcher = true,
    VoidCallback? onOpenHistory,
    ThemeData? theme,
    BiometricService? biometricService,
  }) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: theme ?? AppTheme.light,
          home: Scaffold(
            body: ProfilePage(
              showRoleSwitcher: showRoleSwitcher,
              onOpenHistory: onOpenHistory,
              biometricService:
                  biometricService ??
                  FakeBiometricService(BiometricAuthResult.authenticated),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('profil pasien menampilkan data sosial dan ringkasan riwayat', (
    tester,
  ) async {
    var openedHistory = false;
    await pumpProfile(tester, onOpenHistory: () => openedHistory = true);

    expect(find.text('Maria da Costa Demo'), findsWidgets);
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('Biodata'), findsOneWidget);
    expect(find.text('12 April 1998'), findsOneWidget);
    expect(find.text('Perempuan'), findsOneWidget);
    expect(find.text('Dili (Demo)'), findsOneWidget);
    expect(find.text('Tidak dicatat'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.text('2 pemeriksaan tersimpan'), findsOneWidget);

    expect(find.text('Dokter'), findsNothing);
    expect(find.text('Perawat'), findsNothing);
    expect(find.text('Bidan'), findsNothing);
    expect(find.bySemanticsLabel('Badge role Dokter'), findsNothing);
    expect(find.text('QR Code'), findsOneWidget);
    expect(find.text('Sidik Jari'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Switch Role (SIMULASI)'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('profile-language-card')),
      findsNothing,
    );

    final historyButton = find.text('Lihat Istoria');
    await tester.ensureVisible(historyButton);
    await tester.pumpAndSettle();
    await tester.tap(historyButton);
    expect(openedHistory, isTrue);
  });

  testWidgets('switcher role tidak tampil saat showRoleSwitcher false', (
    tester,
  ) async {
    await pumpProfile(tester, showRoleSwitcher: false);

    expect(find.text('Switch Role (SIMULASI)'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('profile-role-switcher-button')),
      findsNothing,
    );
    expect(find.text('QR Code'), findsOneWidget);
    expect(find.text('Sidik Jari'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });

  testWidgets('tombol Pengaturan membuka halaman Settings', (tester) async {
    await pumpProfile(tester);

    await tapKey(tester, 'profile-settings-button');

    expect(find.byKey(const ValueKey<String>('settings-page')), findsOneWidget);
    expect(find.text('Pengaturan'), findsWidgets);
  });

  testWidgets('switch role mengganti akun dummy dan badge role yang benar', (
    tester,
  ) async {
    await pumpProfile(tester);

    Future<void> switchTo(UserRole role, String expectedName) async {
      await tapKey(tester, 'profile-role-switcher-button');
      expect(find.textContaining('SIMULASI'), findsWidgets);
      await tester.tap(
        find.byKey(ValueKey<String>('role-option-${role.dbValue}')),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(controller.role, role);
      expect(find.text(expectedName), findsWidgets);
    }

    await switchTo(UserRole.doctor, DemoFixtures.doctorName);
    expect(controller.activeUserId, DemoFixtures.doctorId);
    expect(find.text('Dokter'), findsWidgets);
    expect(find.bySemanticsLabel('Badge role Dokter'), findsOneWidget);

    await switchTo(UserRole.nurse, DemoFixtures.nurseName);
    expect(controller.activeUserId, DemoFixtures.nurseId);
    expect(find.bySemanticsLabel('Badge role Perawat'), findsOneWidget);

    await switchTo(UserRole.midwife, DemoFixtures.midwifeName);
    expect(controller.activeUserId, DemoFixtures.midwifeId);
    expect(find.bySemanticsLabel('Badge role Bidan'), findsOneWidget);

    await switchTo(UserRole.patient, 'Maria da Costa Demo');
    expect(controller.activeUserId, DemoFixtures.patient1Id);
    expect(find.bySemanticsLabel('Badge role Pasien'), findsNothing);
    expect(find.bySemanticsLabel('Badge role Dokter'), findsNothing);
  });

  testWidgets('dialog QR menampilkan QR dengan payload non-sensitif', (
    tester,
  ) async {
    await pumpProfile(tester);
    final user = controller.activeUser!;
    final payload = DemoQrPayload.forUser(user);

    await tapKey(tester, 'profile-qr-button');

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text(payload), findsOneWidget);
    expect(find.textContaining('Tidak memuat nama'), findsOneWidget);
    expect(payload.contains(user.fullName), isFalse);
    expect(find.textContaining(user.allergies!), findsNothing);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('sidik jari nyata sukses memetakan pasien demo dan fallback '
      'SIMULASI tersedia', (tester) async {
    final service = FakeBiometricService(BiometricAuthResult.authenticated);
    await pumpProfile(tester, biometricService: service);

    await tapKey(tester, 'profile-fingerprint-button');
    expect(find.textContaining('SIMULASI'), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey<String>('fingerprint-authenticate')),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(service.callCount, 1);
    expect(find.textContaining('Cocok dengan pasien demo'), findsOneWidget);
    expect(find.text('Maria da Costa Demo'), findsWidgets);
    expect(find.textContaining('Status: SIMULASI'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('fingerprint-simulation-start')),
      findsOneWidget,
    );
  });

  testWidgets('profil dengan akun aktif tidak overflow di layar kecil', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await pumpProfile(tester, theme: theme);
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();
    }
  });

  testWidgets('IstoriaMedApp menampilkan profil dari akun aktif dan membuka '
      'tab Istoria', (tester) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: controller,
        showRoleSelectionOnStart: false,
        localeController: LocaleController(initialLocale: const Locale('id')),
      ),
    );
    await tester.pumpAndSettle();

    final profileTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Profil'),
    );
    await tester.tap(profileTab);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maria da Costa Demo'), findsWidgets);
    expect(find.text('2 pemeriksaan tersimpan'), findsOneWidget);

    final historyButton = find.text('Lihat Istoria');
    await tester.ensureVisible(historyButton);
    await tester.pumpAndSettle();
    await tester.tap(historyButton);
    await tester.pumpAndSettle();

    final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
    expect(stack.index, 1);
  });
}
