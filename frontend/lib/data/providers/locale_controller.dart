import 'package:flutter/widgets.dart';

import '../../core/constants/app_settings_keys.dart';
import '../repositories/app_settings_repository.dart';

/// Provider locale aplikasi: default `tet`, pilihan `tet`/`pt`/`id`, dan
/// persistensi ke tabel `app_settings`.
class LocaleController extends ChangeNotifier {
  LocaleController({
    this.settingsRepository,
    Locale initialLocale = defaultLocale,
  }) : _locale = resolveLocale(initialLocale.languageCode);

  static const Locale defaultLocale = Locale('tet');

  static const List<Locale> supportedLocales = <Locale>[
    Locale('tet'),
    Locale('pt'),
    Locale('id'),
  ];

  final AppSettingsRepository? settingsRepository;

  Locale _locale;
  bool _isLoaded = false;

  Locale get locale => _locale;
  bool get isLoaded => _isLoaded;

  /// Memetakan kode bahasa ke locale yang didukung.
  ///
  /// Kode kosong, tidak dikenal, atau `null` jatuh kembali ke [defaultLocale]
  /// (`tet`) sesuai PRD.
  static Locale resolveLocale(String? languageCode) {
    if (languageCode == null) {
      return defaultLocale;
    }
    final normalized = languageCode.trim().toLowerCase();
    for (final locale in supportedLocales) {
      if (locale.languageCode == normalized) {
        return locale;
      }
    }
    return defaultLocale;
  }

  /// Memuat locale tersimpan; bila belum ada, tetap memakai default `tet`.
  Future<void> load() async {
    final repository = settingsRepository;
    if (repository != null) {
      final stored = await repository.getValue(AppSettingsKeys.locale);
      _locale = resolveLocale(stored);
    }
    _isLoaded = true;
    notifyListeners();
  }

  /// Mengganti locale aktif secara instan lalu menyimpannya ke database.
  Future<void> setLocale(Locale next) async {
    final resolved = resolveLocale(next.languageCode);
    if (resolved != _locale) {
      _locale = resolved;
      notifyListeners();
    }
    await settingsRepository?.setValue(
      AppSettingsKeys.locale,
      resolved.languageCode,
    );
  }
}
