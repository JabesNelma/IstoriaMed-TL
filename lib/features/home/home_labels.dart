import '../../app/localization/l10n.dart';
import '../../core/utils/locale_date_formatter.dart';

/// Label tampilan Beranda yang diformat sesuai locale aktif.
abstract final class HomeLabels {
  static String unknown(AppLocalizations l10n) => l10n.unknown;

  static String date(AppLocalizations l10n, DateTime value) {
    return LocaleDateFormatter.date(value, l10n.localeName);
  }

  static String time(DateTime value) => LocaleDateFormatter.time(value);

  static String bloodType(AppLocalizations l10n, String? dbValue) {
    final value = dbValue?.trim();
    if (value == null || value.isEmpty) {
      return unknown(l10n);
    }
    return value;
  }
}
