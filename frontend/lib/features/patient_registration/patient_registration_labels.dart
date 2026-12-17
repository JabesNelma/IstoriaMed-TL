import '../../app/localization/l10n.dart';
import '../../data/models/enums.dart';

/// Label tampilan flow pendaftaran pasien sesuai locale aktif.
abstract final class PatientRegistrationLabels {
  static String title(AppLocalizations l10n) => l10n.registrationTitle;
  static String savedTitle(AppLocalizations l10n) =>
      l10n.registrationSavedTitle;
  static String duplicateTitle(AppLocalizations l10n) =>
      l10n.registrationDuplicateTitle;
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

  static String bloodType(AppLocalizations l10n, BloodType? bloodType) {
    if (bloodType == null) {
      return notRecorded(l10n);
    }
    return bloodType.dbValue;
  }
}
