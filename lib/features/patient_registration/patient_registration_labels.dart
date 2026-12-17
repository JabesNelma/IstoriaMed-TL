import '../../data/models/enums.dart';

/// Label tampilan flow pendaftaran pasien dalam Bahasa Indonesia (sebelum i18n
/// v0.0.17).
abstract final class PatientRegistrationLabels {
  static const String title = 'Daftarkan Pasien Baru';
  static const String savedTitle = 'Pasien berhasil didaftarkan';
  static const String duplicateTitle = 'Kemungkinan duplikasi pasien';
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

  static String bloodType(BloodType? bloodType) {
    if (bloodType == null) {
      return notRecorded;
    }
    return bloodType.dbValue;
  }
}
