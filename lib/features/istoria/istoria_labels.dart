import '../../data/models/enums.dart';
import '../../data/models/prescription.dart';

/// Label tampilan Istoria dalam Bahasa Indonesia (sebelum i18n v0.0.17).
abstract final class IstoriaLabels {
  static const String notRecorded = 'Tidak dicatat';

  static String role(UserRole role) {
    return switch (role) {
      UserRole.patient => 'Pasien',
      UserRole.doctor => 'Dokter',
      UserRole.nurse => 'Perawat',
      UserRole.midwife => 'Bidan',
    };
  }

  static String orNotRecorded(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return notRecorded;
    }
    return trimmed;
  }

  static String date(DateTime? value) {
    if (value == null) {
      return notRecorded;
    }
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final year = value.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  static String dateTime(DateTime? value) {
    if (value == null) {
      return notRecorded;
    }
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${date(local)} $hour:$minute';
  }

  static String systolic(int? value) {
    if (value == null) {
      return notRecorded;
    }
    return '$value mmHg';
  }

  static String diastolic(int? value) {
    if (value == null) {
      return notRecorded;
    }
    return '$value mmHg';
  }

  static String temperature(double? value) {
    if (value == null) {
      return notRecorded;
    }
    return '${_formatNumber(value)} °C';
  }

  static String weight(double? value) {
    if (value == null) {
      return notRecorded;
    }
    return '${_formatNumber(value)} kg';
  }

  static String pulse(int? value) {
    if (value == null) {
      return notRecorded;
    }
    return '$value bpm';
  }

  static String frequency(int perDay) => '$perDay kali per hari';

  static String duration(int days) => '$days hari';

  static String reminderTimes(Prescription prescription) {
    final times = prescription.reminderTimes;
    if (times == null || times.isEmpty) {
      return notRecorded;
    }
    return times.join(', ');
  }

  static String medicationNames(List<Prescription> prescriptions) {
    if (prescriptions.isEmpty) {
      return notRecorded;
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
