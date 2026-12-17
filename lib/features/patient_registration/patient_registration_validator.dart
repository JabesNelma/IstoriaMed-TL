import '../../core/utils/date_codec.dart';

/// Hasil validasi teks tanggal/tahun lahir sebelum disimpan.
class BirthInputValidation {
  const BirthInputValidation({
    this.birthDate,
    this.birthYear,
    this.dateError,
    this.yearError,
    this.groupError,
  });

  final DateTime? birthDate;
  final int? birthYear;
  final String? dateError;
  final String? yearError;
  final String? groupError;

  bool get isValid =>
      dateError == null && yearError == null && groupError == null;
}

/// Validasi input pendaftaran pasien baru.
///
/// Validasi mencegah data rusak (nama kosong, tanggal tidak valid, tanggal di
/// masa depan), bukan membuat penilaian klinis.
abstract final class PatientRegistrationValidator {
  static const int minBirthYear = 1900;
  static const int maxBirthYear = 2200;

  /// Nama wajib diisi; mengembalikan pesan error atau `null` bila valid.
  static String? validateFullName(String value) {
    if (value.trim().isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    return null;
  }

  /// Memvalidasi pasangan input tanggal lahir dan/atau tahun lahir.
  ///
  /// Minimal salah satu harus diisi. Tanggal lahir di masa depan ditolak dan
  /// tahun lahir harus konsisten dengan tanggal lahir bila keduanya diisi.
  static BirthInputValidation validateBirthInput({
    required String birthDateText,
    required String birthYearText,
    required DateTime today,
  }) {
    final dateText = birthDateText.trim();
    final yearText = birthYearText.trim();
    final todayDate = DateTime(today.year, today.month, today.day);

    DateTime? birthDate;
    String? dateError;
    String? yearError;
    String? groupError;

    if (dateText.isEmpty && yearText.isEmpty) {
      groupError = 'Isi tanggal lahir atau tahun lahir';
      return BirthInputValidation(groupError: groupError);
    }

    if (dateText.isNotEmpty) {
      try {
        final parsed = DateCodec.parseDateOnly(dateText);
        if (parsed == null) {
          dateError = 'Tanggal lahir tidak valid';
        } else if (parsed.isAfter(todayDate)) {
          dateError = 'Tanggal lahir tidak boleh di masa depan';
        } else {
          birthDate = parsed;
        }
      } on FormatException {
        dateError = 'Format tanggal harus YYYY-MM-DD';
      }
    }

    int? birthYear;
    if (yearText.isNotEmpty) {
      if (!RegExp(r'^\d{4}$').hasMatch(yearText)) {
        yearError = 'Tahun lahir harus 4 digit (1900–2200)';
      } else {
        final parsedYear = int.parse(yearText);
        if (parsedYear < minBirthYear || parsedYear > maxBirthYear) {
          yearError = 'Tahun lahir harus di antara 1900 dan 2200';
        } else if (parsedYear > todayDate.year) {
          yearError = 'Tahun lahir tidak boleh di masa depan';
        } else {
          birthYear = parsedYear;
        }
      }
    }

    if (birthDate != null && birthYear != null && birthDate.year != birthYear) {
      yearError = 'Tahun lahir tidak sesuai dengan tanggal lahir';
    }

    return BirthInputValidation(
      birthDate: birthDate,
      birthYear: birthYear ?? birthDate?.year,
      dateError: dateError,
      yearError: yearError,
      groupError: groupError,
    );
  }

  /// Teks opsional dinormalisasi: whitespace saja dianggap kosong (`null`).
  static String? normalizeOptionalText(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
