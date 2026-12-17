import '../../data/models/enums.dart';

/// Label tampilan flow pencarian pasien dalam Bahasa Indonesia (sebelum i18n
/// v0.0.17).
abstract final class PatientSearchLabels {
  static const String title = 'Pemeriksaan Pasien';
  static const String notRecorded = 'Tidak dicatat';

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

  static String birthDate(DateTime? birthDate, int? birthYear) {
    if (birthDate != null) {
      return date(birthDate);
    }
    if (birthYear != null) {
      return birthYear.toString();
    }
    return notRecorded;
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
