import 'soap_validator.dart';

/// Label tampilan form SOAP dalam Bahasa Indonesia (sebelum i18n v0.0.17).
abstract final class SoapFormLabels {
  static const String sectionTitle = 'Form SOAP';
  static const String stageTitle =
      'Tahap 2: Subjective, Objective, Assessment & Plan';
  static const String stageNote =
      'Isi keluhan utama dan tanda vital. Diagnosis, resep, dan tanggal '
      'kontrol hanya dapat diisi oleh dokter. Periksa kembali sebelum '
      'menyimpan pemeriksaan.';
  static const String subjectiveSection = 'S — Subjective';
  static const String objectiveSection = 'O — Objective';
  static const String assessmentSection = 'A — Assessment';
  static const String planSection = 'P — Plan';
  static const String assessmentQuickTitle = 'Diagnosis cepat';
  static const String assessmentQuickHint =
      'Pilih salah satu bila sesuai (opsional).';
  static const String freeDiagnosisLabel = 'Diagnosis bebas (opsional)';
  static const String freeDiagnosisHint = 'cth: Gastroenteritis akut';
  static const String planNoteLabel = 'Catatan rencana (opsional)';
  static const String planNoteHint = 'cth: Istirahat, kontrol 3 hari';
  static const String prescriptionsTitle = 'Resep';
  static const String prescriptionsEmptyNote =
      'Belum ada resep. Isi satu item resep atau biarkan kosong.';
  static const String prescriptionItemTitle = 'Resep';
  static const String medicineNameLabel = 'Nama obat *';
  static const String dosageLabel = 'Dosis/aturan pakai *';
  static const String frequencyLabel = 'Frekuensi per hari *';
  static const String durationLabel = 'Durasi (hari) *';
  static const String reminderTimesLabel =
      'Waktu pengingat (HH:mm, pisahkan koma, opsional)';
  static const String reminderTimesHint = 'cth: 08:00, 20:00';
  static const String addPrescription = 'Tambah resep';
  static const String removePrescription = 'Hapus resep';
  static const String nextCheckupLabel = 'Tanggal kontrol (opsional)';
  static const String nextCheckupHint = 'YYYY-MM-DD';
  static const String pickNextCheckup = 'Pilih tanggal kontrol';
  static const String invalidNextCheckupFormat =
      'Format tanggal harus YYYY-MM-DD (cth: 2026-12-31)';
  static const String appointmentSection = 'Tanggal kontrol';
  static const String roleRestrictedTitle = 'Akses A/P terbatas';
  static const String roleRestrictedMessage =
      'Bagian Assessment (A), Plan (P), resep, dan tanggal kontrol hanya '
      'dapat diisi oleh dokter. Perawat dan bidan mengisi S/O saja.';
  static const String summaryDiagnosis = 'Diagnosis';
  static const String summaryPlanNote = 'Catatan rencana';
  static const String summaryPrescriptions = 'Resep';
  static const String summaryPrescriptionEmpty = 'Tidak diisi';
  static const String summaryNextCheckup = 'Tanggal kontrol';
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
  static const String validatedTitle = 'Input SOAP valid';
  static const String validatedStageNote =
      'Nilai sudah tervalidasi dan siap disimpan ke rekam medis.';
  static const String saveButton = 'Simpan Pemeriksaan';
  static const String savingButton = 'Menyimpan...';
  static const String saveSuccess =
      'Pemeriksaan berhasil disimpan ke rekam medis.';
  static const String saveImmutableNote =
      'Catatan pemeriksaan dan metadata pemeriksa tidak dapat diedit atau '
      'dihapus.';
  static const String saveError =
      'Pemeriksaan gagal disimpan. Tidak ada data yang tersimpan; silakan '
      'coba lagi.';
  static const String notAvailableForRole =
      'Tidak tersedia untuk role ini (read-only)';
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
