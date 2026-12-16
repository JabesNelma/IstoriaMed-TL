import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/app/theme/app_theme.dart';

void main() {
  ThemeData themeOf(WidgetTester tester) {
    final context = tester.element(find.byType(Scaffold).first);
    return Theme.of(context);
  }

  test('tema terang dan gelap menggunakan Material 3', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.dark.useMaterial3, isTrue);
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
  });

  testWidgets('mengikuti mode terang dari sistem secara default', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const IstoriaMedApp());

    expect(themeOf(tester).brightness, Brightness.light);
  });

  testWidgets('mengikuti mode gelap dari sistem secara default', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const IstoriaMedApp());

    expect(themeOf(tester).brightness, Brightness.dark);
  });

  testWidgets('themeMode terang memaksa mode terang', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const IstoriaMedApp(themeMode: ThemeMode.light));

    expect(themeOf(tester).brightness, Brightness.light);
  });

  testWidgets('themeMode gelap memaksa mode gelap', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const IstoriaMedApp(themeMode: ThemeMode.dark));

    expect(themeOf(tester).brightness, Brightness.dark);
  });
}
