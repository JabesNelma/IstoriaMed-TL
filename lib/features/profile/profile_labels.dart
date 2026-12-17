import '../../data/models/enums.dart';

/// Label tampilan profil dalam Bahasa Indonesia (sebelum i18n v0.0.17).
abstract final class ProfileLabels {
  static const String notRecorded = 'Tidak dicatat';

  static String role(UserRole role) {
    return switch (role) {
      UserRole.patient => 'Pasien',
      UserRole.doctor => 'Dokter',
      UserRole.nurse => 'Perawat',
      UserRole.midwife => 'Bidan',
    };
  }

  static String roleSummary(UserRole role) {
    return switch (role) {
      UserRole.patient =>
        'Fitur pasien: profil, istoria pribadi, dan notifikasi.',
      UserRole.doctor =>
        'Tenaga medis: fitur pasien + pemeriksaan, SOAP, dan resep.',
      UserRole.nurse => 'Tenaga medis: fitur pasien + pemeriksaan dengan S/O.',
      UserRole.midwife =>
        'Tenaga medis: fitur pasien + pemeriksaan dengan S/O.',
    };
  }

  static String gender(Gender? gender) {
    return switch (gender) {
      null => notRecorded,
      Gender.male => 'Laki-laki',
      Gender.female => 'Perempuan',
      Gender.other => 'Lainnya',
      Gender.unknown => 'Tidak diketahui',
    };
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

  static String birthDate(DateTime? birthDate, int? birthYear) {
    if (birthDate != null) {
      return date(birthDate);
    }
    if (birthYear != null) {
      return birthYear.toString();
    }
    return notRecorded;
  }

  static String orNotRecorded(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return notRecorded;
    }
    return trimmed;
  }
}
