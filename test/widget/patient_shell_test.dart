import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/app/localization/l10n.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/app/shell/app_tab.dart';
import 'package:istoriamed_tl/app/shell/patient_shell.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';

const _pageKeys = <AppTab, ValueKey<String>>{
  AppTab.home: ValueKey<String>('tab-page-home'),
  AppTab.istoria: ValueKey<String>('tab-page-istoria'),
  AppTab.notifications: ValueKey<String>('tab-page-notifications'),
  AppTab.profile: ValueKey<String>('tab-page-profile'),
};

Finder _navLabel(AppTab tab) {
  return find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(tab.label(lookupAppLocalizations(const Locale('id')))),
  );
}

int? _stackIndex(WidgetTester tester) {
  return tester.widget<IndexedStack>(find.byType(IndexedStack)).index;
}

void main() {
  testWidgets('PatientShell menampilkan empat tab dengan Profil paling kanan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: PatientShell(),
      ),
    );

    final navBar = find.byType(NavigationBar);
    expect(navBar, findsOneWidget);

    final destinations = tester
        .widgetList<NavigationDestination>(
          find.descendant(
            of: navBar,
            matching: find.byType(NavigationDestination),
          ),
        )
        .toList();
    expect(
      destinations.map((destination) => destination.label).toList(),
      <String>['Beranda', 'Istoria', 'Notifikasi', 'Profil'],
    );

    final positions = [
      for (final tab in AppTab.values) tester.getCenter(_navLabel(tab)).dx,
    ];
    expect(positions[0], lessThan(positions[1]));
    expect(positions[1], lessThan(positions[2]));
    expect(positions[2], lessThan(positions[3]));

    expect(tester.widget<NavigationBar>(navBar).selectedIndex, 0);
    expect(_stackIndex(tester), 0);

    for (final tab in AppTab.values) {
      expect(
        find.byKey(_pageKeys[tab]!, skipOffstage: false),
        findsOneWidget,
        reason:
            'Halaman ${tab.label(lookupAppLocalizations(const Locale('id')))} harus tersedia di shell',
      );
    }
  });

  testWidgets('Perpindahan ke setiap tab menampilkan halaman yang benar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: PatientShell(),
      ),
    );

    for (final tab in AppTab.values) {
      await tester.tap(_navLabel(tab));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        tab.index,
      );
      expect(_stackIndex(tester), tab.index);
      expect(find.byKey(_pageKeys[tab]!), findsOneWidget);
    }
  });

  testWidgets('State halaman tab dipertahankan saat berpindah tab', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: PatientShell(),
      ),
    );

    final istoriaElementBefore = tester.element(
      find.byKey(_pageKeys[AppTab.istoria]!, skipOffstage: false),
    );

    await tester.tap(_navLabel(AppTab.notifications));
    await tester.pumpAndSettle();
    expect(find.byKey(_pageKeys[AppTab.istoria]!), findsNothing);

    final istoriaElementWhileHidden = tester.element(
      find.byKey(_pageKeys[AppTab.istoria]!, skipOffstage: false),
    );
    expect(identical(istoriaElementBefore, istoriaElementWhileHidden), isTrue);

    await tester.tap(_navLabel(AppTab.istoria));
    await tester.pumpAndSettle();
    expect(find.byKey(_pageKeys[AppTab.istoria]!), findsOneWidget);
  });

  testWidgets('Back button kembali ke Beranda lalu tidak crash di Beranda', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: PatientShell(),
      ),
    );

    await tester.tap(_navLabel(AppTab.profile));
    await tester.pumpAndSettle();
    expect(_stackIndex(tester), AppTab.profile.index);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_stackIndex(tester), AppTab.home.index);
    expect(find.byKey(_pageKeys[AppTab.home]!), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_stackIndex(tester), AppTab.home.index);
  });

  testWidgets('IstoriaMedApp menampilkan empat tab untuk akun pasien default', (
    tester,
  ) async {
    expect(AppConstants.defaultActiveUserId, 'demo-patient-001');

    await tester.pumpWidget(
      IstoriaMedApp(
        localeController: LocaleController(initialLocale: const Locale('id')),
      ),
    );

    for (final tab in AppTab.values) {
      expect(_navLabel(tab), findsOneWidget);
    }
    expect(find.text(AppConstants.demoLabel), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('PatientShell tidak overflow di layar kecil pada semua tab', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 480);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: PatientShell(),
      ),
    );

    for (final tab in AppTab.values) {
      await tester.tap(_navLabel(tab));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason:
            'Overflow pada ${tab.label(lookupAppLocalizations(const Locale('id')))}',
      );
    }
  });
}
