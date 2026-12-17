import 'package:flutter/material.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/core/widgets/state_views.dart';

const _targetSizes = <Size>[Size(320, 480), Size(360, 640), Size(412, 915)];

void main() {
  testWidgets('IstoriaMedApp tidak overflow pada ukuran layar target', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final size in _targetSizes) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(IstoriaMedApp(themeMode: themeMode));
        await tester.pump();

        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow pada $size (${themeMode.name})',
        );
      }
    }
  });

  testWidgets('State views tidak overflow pada layar kecil', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    const longMessage =
        'Pesan ini cukup panjang untuk memastikan teks membungkus dengan '
        'baik tanpa menyebabkan overflow pada layar berukuran kecil.';

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(body: LoadingStateView(message: longMessage)),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'LoadingStateView');

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: ErrorStateView(message: longMessage, onRetry: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'ErrorStateView');

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: EmptyStateView(title: 'Belum ada data', message: longMessage),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'EmptyStateView');
  });
}
