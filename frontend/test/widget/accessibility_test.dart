import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/features/patient_search/patient_search_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/demo_fixtures.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_accessibility_test_',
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

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 70)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: controller,
        showRoleSelectionOnStart: false,
        localeController: LocaleController(initialLocale: const Locale('id')),
      ),
    );
    await settle(tester);
  }

  testWidgets('label aksesibilitas navigasi, tombol +, dan badge DEMO', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpApp(tester);

    expect(find.bySemanticsLabel('Indikator mode demo'), findsWidgets);
    for (final label in ['Beranda', 'Istoria', 'Notifikasi', 'Profil']) {
      expect(find.bySemanticsLabel(RegExp(label)), findsWidgets, reason: label);
    }

    await controller.switchToRole(UserRole.doctor);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Pemeriksaan Pasien'), findsOneWidget);
    for (final label in ['Beranda', 'Istoria', 'Notifikasi', 'Profil']) {
      expect(find.bySemanticsLabel(RegExp(label)), findsWidgets, reason: label);
    }
    semantics.dispose();
  });

  testWidgets('label aksesibilitas Beranda, Notifikasi, Istoria, dan Profil', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpApp(tester);

    expect(
      find.bySemanticsLabel(RegExp(r'Peringatan Alergi.*Penicillin \(demo\)')),
      findsOneWidget,
    );

    await tester.tap(find.text('Notifikasi'));
    await settle(tester);
    expect(find.bySemanticsLabel(RegExp(r'sudah diminum')), findsWidgets);

    await tester.tap(find.text('Istoria'));
    await settle(tester);
    expect(
      find.bySemanticsLabel(RegExp('Buka detail pemeriksaan')),
      findsWidgets,
    );

    await tester.tap(find.text('Profil'));
    await settle(tester);
    expect(find.bySemanticsLabel('QR Code'), findsOneWidget);
    expect(find.bySemanticsLabel('Sidik Jari'), findsOneWidget);
    expect(find.bySemanticsLabel('Pengaturan'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Gambar sampul profil placeholder lokal'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Foto profil placeholder lokal'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('hasil pencarian pasien memiliki label semantics lengkap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await controller.switchToRole(UserRole.doctor);
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: AppTheme.light,
          home: const PatientSearchPage(),
        ),
      ),
    );
    await settle(tester);

    expect(
      find.bySemanticsLabel(
        RegExp('Maria da Costa Demo.*Lahir:.*Jenis kelamin:'),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('state loading, error, dan empty dapat dibaca screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: const Scaffold(
          body: LoadingStateView(message: 'Memuat data pasien'),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Memuat data pasien'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: ErrorStateView(
            message: 'Database lokal tidak dapat dibuka.',
            onRetry: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Coba lagi'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Database lokal tidak dapat dibuka')),
      findsWidgets,
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: const Scaffold(
          body: EmptyStateView(
            title: 'Belum ada data',
            message: 'Data akan tampil di sini.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Belum ada data')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('target sentuh utama memiliki ukuran minimal 48 dp', (
    tester,
  ) async {
    await pumpApp(tester);

    final navDestinations = find.byType(NavigationDestination);
    expect(navDestinations, findsNWidgets(4));
    for (var index = 0; index < 4; index++) {
      final size = tester.getSize(navDestinations.at(index));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    await controller.switchToRole(UserRole.doctor);
    await tester.pumpAndSettle();
    for (final key in ['medical-nav-home', 'medical-exam-button']) {
      final size = tester.getSize(find.byKey(ValueKey<String>(key)));
      expect(size.width, greaterThanOrEqualTo(48), reason: key);
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }

    await tester.tap(find.byKey(const ValueKey<String>('medical-nav-profile')));
    await settle(tester);
    for (final key in [
      'profile-qr-button',
      'profile-fingerprint-button',
      'profile-settings-button',
    ]) {
      final size = tester.getSize(find.byKey(ValueKey<String>(key)));
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
  });
}
