import '../../app/localization/l10n.dart';
import '../../core/utils/locale_date_formatter.dart';
import '../../data/models/enums.dart';
import '../../data/models/prescription.dart';

/// Label tampilan Istoria yang diformat sesuai locale aktif.
abstract final class IstoriaLabels {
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

  static String orNotRecorded(AppLocalizations l10n, String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return notRecorded(l10n);
    }
    return trimmed;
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

  static String systolic(AppLocalizations l10n, int? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    return '$value ${l10n.unitBloodPressure}';
  }

  static String diastolic(AppLocalizations l10n, int? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    return '$value ${l10n.unitBloodPressure}';
  }

  static String temperature(AppLocalizations l10n, double? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    return '${_formatNumber(value)} ${l10n.unitTemperature}';
  }

  static String weight(AppLocalizations l10n, double? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    return '${_formatNumber(value)} ${l10n.unitWeight}';
  }

  static String pulse(AppLocalizations l10n, int? value) {
    if (value == null) {
      return notRecorded(l10n);
    }
    return '$value ${l10n.unitPulse}';
  }

  static String frequency(AppLocalizations l10n, int perDay) {
    return l10n.frequencyPerDay(perDay);
  }

  static String duration(AppLocalizations l10n, int days) {
    return l10n.durationDays(days);
  }

  static String reminderTimes(
    AppLocalizations l10n,
    Prescription prescription,
  ) {
    final times = prescription.reminderTimes;
    if (times == null || times.isEmpty) {
      return notRecorded(l10n);
    }
    return times.join(', ');
  }

  static String medicationNames(
    AppLocalizations l10n,
    List<Prescription> prescriptions,
  ) {
    if (prescriptions.isEmpty) {
      return notRecorded(l10n);
    }
    return prescriptions.map((item) => item.medicineName).join(', ');
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toString();
  }
}
