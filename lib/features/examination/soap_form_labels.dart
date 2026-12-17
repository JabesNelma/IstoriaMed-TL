import 'soap_validator.dart';

/// Label tampilan form SOAP dalam Bahasa Indonesia (sebelum i18n v0.0.17).
abstract final class SoapFormLabels {
  static const String sectionTitle = 'Form SOAP';
  static const String stageTitle = 'Tahap 1: Subjective & Objective';
  static const String stageNote =
      'Isi keluhan utama dan tanda vital. Bagian Assessment (A), Plan (P), '
      'dan penyimpanan permanen tersedia pada tahap roadmap berikutnya.';
  static const String subjectiveSection = 'S — Subjective';
  static const String objectiveSection = 'O — Objective';
  static const String complaintLabel = 'Keluhan utama *';
  static const String complaintHint = 'cth: Keluhan utama pasien';
  static const String complaintDetailLabel = 'Deskripsi tambahan (opsional)';
  static const String systolicLabel = 'Tekanan darah sistolik (mmHg)';
  static const String diastolicLabel = 'Tekanan darah diastolik (mmHg)';
  static const String temperatureLabel = 'Suhu tubuh (°C)';
  static const String weightLabel = 'Berat badan (kg)';
  static const String pulseLabel = 'Denyut nadi (bpm)';
  static const String optionalHint = 'Opsional — boleh dikosongkan';
  static const String submitButton = 'Validasi Form SOAP';
  static const String validatedTitle = 'Input S & O valid';
  static const String validatedStageNote =
      'Nilai sudah tervalidasi. Belum disimpan ke rekam medis pada tahap ini.';
  static const String notFilled = 'Tidak diisi';
  static const String extremeDialogTitle = 'Konfirmasi nilai ekstrem';
  static const String extremeDialogMessage =
      'Beberapa nilai berada di luar rentang input yang wajar. Periksa kembali '
      'sebelum melanjutkan. Nilai tidak akan dikoreksi otomatis.';
  static const String extremeCancel = 'Periksa Kembali';
  static const String extremeConfirm = 'Tetap Lanjutkan';

  static String fieldName(SoapVitalField field) {
    return switch (field) {
      SoapVitalField.systolic => 'Tekanan darah sistolik',
      SoapVitalField.diastolic => 'Tekanan darah diastolik',
      SoapVitalField.temperature => 'Suhu tubuh',
      SoapVitalField.weight => 'Berat badan',
      SoapVitalField.pulse => 'Denyut nadi',
    };
  }

  static String unit(SoapVitalField field) {
    return switch (field) {
      SoapVitalField.systolic => 'mmHg',
      SoapVitalField.diastolic => 'mmHg',
      SoapVitalField.temperature => '°C',
      SoapVitalField.weight => 'kg',
      SoapVitalField.pulse => 'bpm',
    };
  }

  static String extremeWarning(SoapExtremeWarning warning) {
    final name = fieldName(warning.field);
    final unitLabel = unit(warning.field);
    return '$name (${formatNumber(warning.value)} $unitLabel) di luar '
        'rentang wajar ${formatNumber(warning.minAllowed)}–'
        '${formatNumber(warning.maxAllowed)} $unitLabel.';
  }

  static String systolic(int? value) {
    return value == null ? notFilled : '$value mmHg';
  }

  static String diastolic(int? value) {
    return value == null ? notFilled : '$value mmHg';
  }

  static String temperature(double? value) {
    return value == null ? notFilled : '${formatNumber(value)} °C';
  }

  static String weight(double? value) {
    return value == null ? notFilled : '${formatNumber(value)} kg';
  }

  static String pulse(int? value) {
    return value == null ? notFilled : '$value bpm';
  }

  static String bloodPressure(int? systolic, int? diastolic) {
    if (systolic == null && diastolic == null) {
      return notFilled;
    }
    final systolicText = systolic?.toString() ?? '—';
    final diastolicText = diastolic?.toString() ?? '—';
    return '$systolicText/$diastolicText mmHg';
  }

  static String formatNumber(num value) {
    if (value is int) {
      return value.toString();
    }
    final asDouble = value.toDouble();
    if (asDouble == asDouble.roundToDouble()) {
      return asDouble.round().toString();
    }
    return asDouble.toString();
  }
}
