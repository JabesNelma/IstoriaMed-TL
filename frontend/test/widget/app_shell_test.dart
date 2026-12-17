import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/shell/app_shell.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';
import 'package:istoriamed_tl/core/widgets/demo_badge.dart';

void main() {
  testWidgets('AppShell menampilkan AppBar, indikator DEMO, dan SafeArea', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: AppShell(),
      ),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text(AppConstants.appName), findsWidgets);
    expect(find.byType(DemoBadge), findsOneWidget);
    expect(find.text(AppConstants.demoLabel), findsOneWidget);
    expect(find.byType(SafeArea), findsWidgets);
  });

  testWidgets('AppShell menerima konten body kustom', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: AppShell(body: Center(child: Text('Konten fitur'))),
      ),
    );

    expect(find.text('Konten fitur'), findsOneWidget);
    expect(find.text(AppConstants.demoLabel), findsOneWidget);
  });
}
