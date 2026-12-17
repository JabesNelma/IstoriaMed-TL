/// Model read-only untuk ringkasan Beranda pasien aktif.
///
/// Seluruh data dihitung dari database lokal melalui repository dan hanya
/// mencakup `patient_id` akun aktif.
library;

/// Status pengetahuan alergi pasien.
///
/// Nilai `NULL`/kosong dibedakan dari catatan eksplisit "tidak ada alergi"
/// agar UI tidak menampilkan nilai kosong yang ambigu.
enum AllergyStatus {
  /// Alergi belum diketahui atau belum dicatat (`NULL`/kosong).
  unknown,

  /// Catatan eksplisit bahwa pasien tidak memiliki alergi yang diketahui.
  none,

  /// Terdapat alergi yang tercatat.
  recorded;

  /// Mengklasifikasikan teks alergi dari kolom `users.allergies`.
  static AllergyStatus fromRaw(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) {
      return AllergyStatus.unknown;
    }
    final mentionsAllergy =
        normalized.contains('alerg') || normalized.contains('allerg');
    final hasNoneMarker =
        normalized.contains('tidak ada') ||
        normalized.contains('sem ') ||
        normalized.contains('none') ||
        normalized.contains('no known');
    if (mentionsAllergy && hasNoneMarker) {
      return AllergyStatus.none;
    }
    return AllergyStatus.recorded;
  }
}

/// Satu dosis obat terjadwal hari ini dari resep aktif.
class MedicationDose {
  const MedicationDose({
    required this.prescriptionId,
    required this.medicineName,
    required this.dosage,
    required this.scheduledLocal,
  });

  final String prescriptionId;
  final String medicineName;
  final String dosage;
  final DateTime scheduledLocal;

  /// Menit sejak tengah malam waktu lokal untuk pengurutan jadwal.
  int get minutesOfDay => scheduledLocal.hour * 60 + scheduledLocal.minute;
}

/// Jadwal kontrol berikutnya yang masih relevan.
class UpcomingCheckup {
  const UpcomingCheckup({
    required this.recordId,
    required this.date,
    required this.facilityName,
  });

  final String recordId;
  final DateTime date;
  final String facilityName;
}

/// Ringkasan Beranda yang hanya berasal dari data pasien aktif.
class HomeSummary {
  const HomeSummary({
    required this.medicationDoses,
    required this.hasScheduledDosesToday,
    required this.nextCheckup,
  });

  const HomeSummary.empty()
    : medicationDoses = const <MedicationDose>[],
      hasScheduledDosesToday = false,
      nextCheckup = null;

  /// Dosis obat hari ini yang belum ditandai selesai, terurut waktu lokal.
  final List<MedicationDose> medicationDoses;

  /// Apakah ada dosis terjadwal hari ini (termasuk yang sudah selesai).
  final bool hasScheduledDosesToday;

  /// Jadwal kontrol terdekat pada atau setelah hari ini, bila ada.
  final UpcomingCheckup? nextCheckup;
}
