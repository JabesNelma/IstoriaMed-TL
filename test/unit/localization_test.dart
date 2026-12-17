import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/utils/locale_date_formatter.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
import 'package:istoriamed_tl/l10n/generated/app_localizations.dart';

Map<String, String> _loadArb(String languageCode) {
  final file = File('lib/l10n/app_$languageCode.arb');
  final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return <String, String>{
    for (final entry in raw.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value as String,
  };
}

void main() {
  group('ARB localization', () {
    test('semua locale memiliki key yang sama dan tidak kosong', () {
      final tet = _loadArb('tet');
      final pt = _loadArb('pt');
      final id = _loadArb('id');

      expect(tet, isNotEmpty);
      expect(pt.keys.toSet(), tet.keys.toSet());
      expect(id.keys.toSet(), tet.keys.toSet());
      for (final entry in tet.entries) {
        expect(pt[entry.key]!.trim(), isNotEmpty, reason: entry.key);
        expect(id[entry.key]!.trim(), isNotEmpty, reason: entry.key);
      }
    });

    test(
      'locale default adalah tet dan locale tak dikenal fallback ke tet',
      () {
        expect(LocaleController.defaultLocale, const Locale('tet'));
        expect(LocaleController.resolveLocale(null), const Locale('tet'));
        expect(LocaleController.resolveLocale(''), const Locale('tet'));
        expect(LocaleController.resolveLocale('fr'), const Locale('tet'));
        expect(LocaleController.resolveLocale('pt'), const Locale('pt'));
        expect(LocaleController.resolveLocale('id'), const Locale('id'));
        expect(LocaleController.resolveLocale('tet'), const Locale('tet'));
      },
    );

    test('semua locale menghasilkan label penting yang tidak kosong', () {
      final requiredKeys = <String Function(AppLocalizations)>[
        (l) => l.tabHome,
        (l) => l.tabIstoria,
        (l) => l.tabNotifications,
        (l) => l.tabProfile,
        (l) => l.homeTitle,
        (l) => l.istoriaTitle,
        (l) => l.notificationsHeaderTitle,
        (l) => l.profileTitle,
        (l) => l.profileQrButton,
        (l) => l.profileFingerprintButton,
        (l) => l.languageTitle,
        (l) => l.settingsTitle,
        (l) => l.settingsSubtitle,
        (l) => l.biometricVerifyButton,
        (l) => l.biometricAuthUnavailable,
        (l) => l.patientSearchTitle,
        (l) => l.registrationTitle,
        (l) => l.soapSectionTitle,
        (l) => l.soapSaveButton,
        (l) => l.validationNameRequired,
        (l) => l.roleSelectionTitle,
        (l) => l.roleSelectionSubtitle,
        (l) => l.roleSelectionDemoLabel,
        (l) => l.roleSelectionDemoNote,
        (l) => l.roleSelectionContinue,
        (l) => l.roleSelectionContinuing,
        (l) => l.roleSelectionError,
        (l) => l.roleSelectionNoAccount,
        (l) => l.roleAdmin,
        (l) => l.profileRoleSummaryAdmin,
        (l) => l.adminTabOverview,
        (l) => l.adminTabConsultations,
        (l) => l.adminTabStock,
        (l) => l.adminTabSchedules,
        (l) => l.adminOverviewTitle,
        (l) => l.adminConsultationsTitle,
        (l) => l.adminStockTitle,
        (l) => l.adminSchedulesTitle,
      ];
      for (final locale in LocaleController.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        for (final read in requiredKeys) {
          expect(read(l10n).trim(), isNotEmpty, reason: locale.languageCode);
        }
      }
    });

    test('terjemahan locale berbeda untuk teks UI utama', () {
      final tet = lookupAppLocalizations(const Locale('tet'));
      final pt = lookupAppLocalizations(const Locale('pt'));
      final id = lookupAppLocalizations(const Locale('id'));
      expect(tet.tabHome, 'Uma');
      expect(pt.tabHome, 'Início');
      expect(id.tabHome, 'Beranda');
      expect(tet.tabNotifications, isNot(pt.tabNotifications));
      expect(tet.roleSelectionTitle, isNot(pt.roleSelectionTitle));
      expect(tet.roleSelectionTitle, isNot(id.roleSelectionTitle));
      expect(tet.roleSelectionContinue, isNot(id.roleSelectionContinue));
    });

    test('format tanggal mengikuti locale', () {
      final date = DateTime(2026, 12, 17, 9, 30);
      expect(LocaleDateFormatter.date(date, 'tet'), '17 Dezembru 2026');
      expect(LocaleDateFormatter.date(date, 'pt'), '17 de dezembro de 2026');
      expect(LocaleDateFormatter.date(date, 'id'), '17 Desember 2026');
      expect(
        LocaleDateFormatter.dateTime(date, 'id'),
        '17 Desember 2026 09:30',
      );
      expect(
        LocaleDateFormatter.dateTime(date, 'tet'),
        '17 Dezembru 2026 09:30',
      );
    });
  });
}
