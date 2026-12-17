import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/core/biometric/biometric_service.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/features/patient_search/patient_search_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_biometric_service.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_biometric_widget_test_',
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
    await controller.switchToRole(UserRole.doctor);
  });

  tearDown(() async {
    controller.dispose();
    await appDatabase.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> waitForDb(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openBiometricDialog(
    WidgetTester tester,
    BiometricService service,
  ) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: AppTheme.light,
          home: PatientSearchPage(biometricService: service),
        ),
      ),
    );
    await waitForDb(tester);
    final button = find.byKey(
      const ValueKey<String>('patient-search-biometric'),
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('biometric-identification-dialog')),
      findsOneWidget,
    );
  }

  Future<void> tapAuthenticate(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey<String>('biometric-authenticate')),
    );
    await waitForDb(tester);
  }

  testWidgets('verifikasi sukses memilih pasien demo terpeta', (tester) async {
    final service = FakeBiometricService(BiometricAuthResult.authenticated);
    await openBiometricDialog(tester, service);

    await tapAuthenticate(tester);

    expect(service.callCount, 1);
    expect(
      tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('biometric-matched-patient-name'),
            ),
          )
          .data,
      'Maria da Costa Demo',
    );
    expect(
      find.byKey(const ValueKey<String>('biometric-open-examination')),
      findsOneWidget,
    );
  });

  testWidgets('verifikasi gagal menampilkan error dan fallback SIMULASI', (
    tester,
  ) async {
    final service = FakeBiometricService(BiometricAuthResult.failed);
    await openBiometricDialog(tester, service);

    await tapAuthenticate(tester);

    expect(service.callCount, 1);
    expect(
      find.byKey(const ValueKey<String>('biometric-auth-error')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Verifikasi sidik jari gagal. Coba lagi atau gunakan simulasi.',
      ),
      findsOneWidget,
    );
    final fallback = find.byKey(
      const ValueKey<String>('biometric-simulation-start'),
    );
    expect(fallback, findsOneWidget);
    expect(find.textContaining('SIMULASI'), findsWidgets);

    await tester.tap(fallback);
    await waitForDb(tester);

    expect(
      tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('biometric-matched-patient-name'),
            ),
          )
          .data,
      'Maria da Costa Demo',
    );
  });

  testWidgets('verifikasi dibatalkan menampilkan pesan batal', (tester) async {
    final service = FakeBiometricService(BiometricAuthResult.cancelled);
    await openBiometricDialog(tester, service);

    await tapAuthenticate(tester);

    expect(find.text('Verifikasi sidik jari dibatalkan.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('biometric-simulation-start')),
      findsOneWidget,
    );
  });

  testWidgets(
    'perangkat tanpa biometrik menampilkan error jelas dan fallback simulasi '
    'tetap berfungsi',
    (tester) async {
      final service = FakeBiometricService(BiometricAuthResult.unavailable);
      await openBiometricDialog(tester, service);

      await tapAuthenticate(tester);

      expect(
        find.text(
          'Perangkat ini tidak mendukung biometrik atau plugin tidak tersedia.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('biometric-simulation-start')),
        findsOneWidget,
      );
      expect(find.textContaining('SIMULASI'), findsWidgets);

      await tester.tap(
        find.byKey(const ValueKey<String>('biometric-simulation-start')),
      );
      await waitForDb(tester);

      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('biometric-matched-patient-name'),
              ),
            )
            .data,
        'Maria da Costa Demo',
      );
      expect(find.textContaining('Status: SIMULASI'), findsOneWidget);
      expect(controller.activeUserId, DemoFixtures.doctorId);
    },
  );
}
