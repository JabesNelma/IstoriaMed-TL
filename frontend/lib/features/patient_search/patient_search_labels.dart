import '../../app/localization/l10n.dart';
import '../../core/utils/locale_date_formatter.dart';
import '../../data/models/enums.dart';

/// Label tampilan flow pencarian pasien sesuai locale aktif.
abstract final class PatientSearchLabels {
  static String title(AppLocalizations l10n) => l10n.patientSearchTitle;
  static String notRecorded(AppLocalizations l10n) => l10n.notRecorded;

  static String gender(AppLocalizations l10n, Gender? gender) {
    return switch (gender) {
      null => notRecorded(l10n),
      Gender.male => l10n.genderMale,
      Gender.female => l10n.genderFemale,
      Gender.other => l10n.genderOther,
      Gender.unknown => l10n.genderUnknown,
    };
  }

  static String date(AppLocalizations l10n, DateTime? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    return LocaleDateFormatter.date(value, l10n.localeName);
  }

  static String birthDate(
    AppLocalizations l10n,
    DateTime? birthDate,
    int? birthYear,
  ) {
    if (birthDate != null) {
      return date(l10n, birthDate);
    }
    if (birthYear != null) {
      return birthYear.toString();
    }
    return notRecorded(l10n);
  }

  /// Menyamarkan identifier internal agar tidak ditampilkan utuh di daftar
  /// hasil pencarian.
  static String maskId(String id) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) {
      return '••••';
    }
    if (trimmed.length <= 8) {
      return '${trimmed.substring(0, 1)}••••'
          '${trimmed.substring(trimmed.length - 1)}';
    }
    return '${trimmed.substring(0, 4)}••••'
        '${trimmed.substring(trimmed.length - 4)}';
  }
}
