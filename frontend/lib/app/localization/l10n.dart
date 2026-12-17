import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../l10n/generated/app_localizations.dart';

export '../../l10n/generated/app_localizations.dart';

/// Akses singkat ke [AppLocalizations] dari [BuildContext].
extension AppLocalizationContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Delegates localization aplikasi.
///
/// Flutter Material/Cupertino belum menyediakan locale `tet`, sehingga locale
/// Tetum memakai fallback Português untuk teks bawaan Material/Cupertino.
/// Teks aplikasi tetap sepenuhnya memakai ARB Tetum.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      _FallbackMaterialLocalizationsDelegate(),
      _FallbackCupertinoLocalizationsDelegate(),
      GlobalWidgetsLocalizations.delegate,
    ];

Locale _materialFallbackLocale(Locale locale) {
  if (locale.languageCode == 'tet') {
    return const Locale('pt');
  }
  return locale;
}

class _FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    return GlobalMaterialLocalizations.delegate.load(
      _materialFallbackLocale(locale),
    );
  }

  @override
  bool shouldReload(covariant _FallbackMaterialLocalizationsDelegate old) =>
      false;
}

class _FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    return GlobalCupertinoLocalizations.delegate.load(
      _materialFallbackLocale(locale),
    );
  }

  @override
  bool shouldReload(covariant _FallbackCupertinoLocalizationsDelegate old) =>
      false;
}
