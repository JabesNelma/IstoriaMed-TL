import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/providers/active_account_scope.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import '../helpers/demo_fixtures.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/user.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/features/examination/patient_examination_page.dart';
import 'package:istoriamed_tl/features/patient_registration/patient_registration_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Launcher extends StatelessWidget {
  const _Launcher({required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          key: const ValueKey<String>('open-page'),
          onPressed: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: builder));
          },
          child: const Text('Buka'),
        ),
      ),
    );
  }
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late ActiveAccountController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_unsaved_changes_test_',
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

  Future<void> pumpLauncher(WidgetTester tester, WidgetBuilder builder) async {
    await tester.pumpWidget(
      ActiveAccountScope(
        controller: controller,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: AppTheme.light,
          home: _Launcher(builder: builder),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('open-page')));
    await settle(tester);
  }

  testWidgets('form pendaftaran meminta konfirmasi sebelum keluar', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpLauncher(tester, (_) => const PatientRegistrationPage());

    expect(
      find.byKey(const ValueKey<String>('patient-registration-form')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('patient-registration-name')),
      'Pasien Belum Disimpan',
    );
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('unsaved-changes-dialog')),
      findsOneWidget,
    );
    expect(find.text('Perubahan belum disimpan'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('patient-registration-form')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('unsaved-changes-stay')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('unsaved-changes-dialog')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('patient-registration-form')),
      findsOneWidget,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('unsaved-changes-discard')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('patient-registration-form')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('open-page')), findsOneWidget);
  });

  testWidgets('form pendaftaran bersih dapat ditutup tanpa dialog', (
    tester,
  ) async {
    await controller.switchToRole(UserRole.doctor);
    await pumpLauncher(tester, (_) => const PatientRegistrationPage());

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('unsaved-changes-dialog')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('open-page')), findsOneWidget);
  });

  testWidgets('form SOAP meminta konfirmasi sebelum keluar', (tester) async {
    await controller.switchToRole(UserRole.doctor);
    final patient = await tester.runAsync(
      () => UserRepository(appDatabase).requireById(DemoFixtures.patient1Id),
    );
    final User selectedPatient = patient!;

    await pumpLauncher(
      tester,
      (_) => PatientExaminationPage(patient: selectedPatient),
    );

    expect(
      find.byKey(const ValueKey<String>('soap-form-card')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('soap-subjective')),
      'Keluhan belum disimpan',
    );
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('unsaved-changes-dialog')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('soap-form-card')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('unsaved-changes-discard')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('soap-form-card')), findsNothing);
    expect(find.byKey(const ValueKey<String>('open-page')), findsOneWidget);
  });
}
