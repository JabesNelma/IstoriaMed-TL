import 'dart:io';

import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/features/home/home_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _seedTime = DateTime(2026, 12, 17, 8, 0);
final _homeTime = DateTime(2026, 12, 17, 9, 0);

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_home_widget_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => _seedTime,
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

  Future<void> settleAsync(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpHome(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: theme ?? AppTheme.light,
          home: Scaffold(body: HomePage(clock: () => _homeTime)),
        ),
      ),
    );
    await settleAsync(tester);
  }

  testWidgets(
    'beranda pasien menampilkan identitas darurat, obat, dan kontrol',
    (tester) async {
      await pumpHome(tester);

      expect(
        find.byKey(const ValueKey<String>('home-emergency-card')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('home-blood-type')))
            .data,
        'O+',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('home-allergy-value')),
            )
            .data,
        'Penicillin (demo)',
      );
      expect(find.text('Peringatan Alergi'), findsOneWidget);
      expect(find.textContaining('Verifikasi alergi'), findsOneWidget);

      expect(find.text('Jadwal Obat Hari Ini'), findsOneWidget);
      for (final key in <String>[
        'home-dose-demo-rx-001-07:00',
        'home-dose-demo-rx-002-08:00',
        'home-dose-demo-rx-001-13:00',
        'home-dose-demo-rx-001-19:00',
      ]) {
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget);
      }
      final doseKeys = <String>[
        'home-dose-demo-rx-001-07:00',
        'home-dose-demo-rx-002-08:00',
        'home-dose-demo-rx-001-13:00',
        'home-dose-demo-rx-001-19:00',
      ];
      final positions = [
        for (final key in doseKeys)
          tester.getTopLeft(find.byKey(ValueKey<String>(key))).dy,
      ];
      for (var i = 1; i < positions.length; i++) {
        expect(positions[i], greaterThan(positions[i - 1]));
      }
      expect(find.text('Paracetamol (demo)'), findsNWidgets(3));
      expect(find.text('Amlodipine (demo)'), findsOneWidget);

      expect(find.text('Jadwal Kontrol Berikutnya'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('home-checkup-date')),
            )
            .data,
        '20 Desember 2026',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('home-checkup-facility')),
            )
            .data,
        DemoFixtures.nurseFacility,
      );

      // Data pasien lain tidak boleh tampil di beranda akun aktif.
      expect(find.textContaining('Malaria'), findsNothing);
      expect(find.textContaining('Domingos'), findsNothing);
      expect(find.textContaining('Ana Soares'), findsNothing);
    },
  );

  testWidgets('alergi belum diketahui dibedakan dari tidak ada alergi', (
    tester,
  ) async {
    await controller.setActiveUser(DemoFixtures.patient2Id);
    await pumpHome(tester);

    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('home-blood-type')))
          .data,
      'A+',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('home-allergy-value')),
          )
          .data,
      'Tidak diketahui',
    );
    expect(find.text('Peringatan Alergi'), findsNothing);
    expect(find.textContaining('Tidak ada alergi'), findsNothing);
    expect(find.textContaining('Belum ada catatan alergi'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('home-medication-empty')),
      findsOneWidget,
    );
    expect(find.text('Tidak ada jadwal obat hari ini.'), findsOneWidget);
    expect(find.text('Belum ada jadwal kontrol berikutnya.'), findsOneWidget);
    expect(find.textContaining('Penicillin'), findsNothing);
    expect(find.textContaining('Paracetamol'), findsNothing);
  });

  testWidgets(
    'jalur alergi eksplisit "tidak ada alergi" berbeda dari unknown',
    (tester) async {
      await controller.setActiveUser(DemoFixtures.patient3Id);
      await pumpHome(tester);

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('home-blood-type')))
            .data,
        'Tidak diketahui',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('home-allergy-value')),
            )
            .data,
        'Tidak ada alergi yang diketahui (demo)',
      );
      expect(find.text('Peringatan Alergi'), findsNothing);
      expect(find.textContaining('Belum ada catatan alergi'), findsNothing);
      expect(
        find.textContaining('Tidak ada alergi yang tercatat'),
        findsOneWidget,
      );
    },
  );

  testWidgets('pergantian akun aktif memuat ulang data beranda tanpa bocor', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.text('Penicillin (demo)'), findsOneWidget);
    expect(find.text('Paracetamol (demo)'), findsNWidgets(3));

    await tester.runAsync(
      () => controller.setActiveUser(DemoFixtures.patient2Id),
    );
    await settleAsync(tester);

    expect(find.text('Penicillin (demo)'), findsNothing);
    expect(find.text('Paracetamol (demo)'), findsNothing);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('home-allergy-value')),
          )
          .data,
      'Tidak diketahui',
    );
    expect(find.text('Tidak ada jadwal obat hari ini.'), findsOneWidget);
  });

  testWidgets('beranda dengan akun tidak tersedia menampilkan empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        theme: AppTheme.light,
        home: Scaffold(body: HomePage(clock: () => _homeTime)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.textContaining('Akun aktif belum dimuat'), findsOneWidget);
  });

  testWidgets('beranda tidak overflow di layar kecil pada terang dan gelap', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await pumpHome(tester, theme: theme);
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 700),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
