import '../../app/localization/l10n.dart';
import '../../core/utils/locale_date_formatter.dart';
import '../../data/models/enums.dart';

/// Label tampilan profil yang diformat sesuai locale aktif.
abstract final class ProfileLabels {
  static String notRecorded(AppLocalizations l10n) => l10n.notRecorded;

  static String role(AppLocalizations l10n, UserRole role) {
    return switch (role) {
      UserRole.patient => l10n.rolePatient,
      UserRole.doctor => l10n.roleDoctor,
      UserRole.nurse => l10n.roleNurse,
      UserRole.midwife => l10n.roleMidwife,
      UserRole.admin => l10n.roleAdmin,
    };
  }

  static String roleSummary(AppLocalizations l10n, UserRole role) {
    return switch (role) {
      UserRole.patient => l10n.profileRoleSummaryPatient,
      UserRole.doctor => l10n.profileRoleSummaryDoctor,
      UserRole.nurse => l10n.profileRoleSummaryNurse,
      UserRole.midwife => l10n.profileRoleSummaryMidwife,
      UserRole.admin => l10n.profileRoleSummaryAdmin,
    };
  }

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

  static String dateTime(AppLocalizations l10n, DateTime? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    final local = value.toLocal();
    return '${date(l10n, local)} ${LocaleDateFormatter.time(local)}';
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

  static String orNotRecorded(AppLocalizations l10n, String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return notRecorded(l10n);
    }
    return trimmed;
  }
}
