import '../../app/localization/l10n.dart';
import '../../core/utils/date_codec.dart';

/// Hasil validasi tanggal lahir sebelum disimpan.
///
/// `birth_year` diturunkan otomatis dari `birth_date` agar tetap kompatibel
/// dengan schema dan repository lama.
class BirthInputValidation {
  const BirthInputValidation({this.birthDate, this.birthYear, this.dateError});

  final DateTime? birthDate;
  final int? birthYear;
  final String? dateError;

  bool get isValid =>
      dateError == null && birthDate != null && birthYear != null;
}

/// Validasi input pendaftaran pasien baru.
///
/// Validasi mencegah data rusak (nama kosong, tanggal tidak valid, tanggal di
/// masa depan), bukan membuat penilaian klinis.
abstract final class PatientRegistrationValidator {
  static const int minBirthYear = 1900;
  static const int maxBirthYear = 2200;

  /// Nama wajib diisi; mengembalikan pesan error atau `null` bila valid.
  static String? validateFullName(AppLocalizations l10n, String value) {
    if (value.trim().isEmpty) {
      return l10n.validationNameRequired;
    }
    return null;
  }

  /// Memvalidasi tanggal lahir wajib diisi.
  ///
  /// Tanggal lahir di masa depan ditolak. Tahun lahir diturunkan dari tanggal
  /// lahir sehingga tidak perlu input terpisah.
  static BirthInputValidation validateBirthInput({
    required AppLocalizations l10n,
    required String birthDateText,
    required DateTime today,
  }) {
    final dateText = birthDateText.trim();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (dateText.isEmpty) {
      return BirthInputValidation(dateError: l10n.validationBirthGroup);
    }

    try {
      final parsed = DateCodec.parseDateOnly(dateText);
      if (parsed == null) {
        return BirthInputValidation(dateError: l10n.validationBirthInvalid);
      }
      if (parsed.isAfter(todayDate)) {
        return BirthInputValidation(dateError: l10n.validationBirthFuture);
      }
      return BirthInputValidation(birthDate: parsed, birthYear: parsed.year);
    } on FormatException {
      return BirthInputValidation(dateError: l10n.validationDateFormat);
    }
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
