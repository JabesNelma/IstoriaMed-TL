/// Status alergi pasien pada ringkasan pra-pemeriksaan.
///
/// Membedakan data yang belum diketahui dari pernyataan eksplisit bahwa pasien
/// tidak memiliki alergi yang diketahui.
enum AllergyStatus {
  /// Data alergi belum diisi (`NULL`/kosong) sehingga belum diketahui.
  unknown,

  /// Tercatat eksplisit bahwa tidak ada alergi yang diketahui.
  noneKnown,

  /// Alergi tercatat dan wajib ditampilkan sebagai peringatan.
  recorded,
}

/// Ringkasan alergi yang siap ditampilkan di UI.
class AllergySummary {
  const AllergySummary({required this.status, this.text});

  final AllergyStatus status;
  final String? text;

  bool get isWarning => status == AllergyStatus.recorded;
}

/// Label tampilan ringkasan pra-pemeriksaan dalam Bahasa Indonesia (sebelum
/// i18n v0.0.17).
abstract final class PreExaminationLabels {
  static const String sectionTitle = 'Ringkasan pra-pemeriksaan';
  static const String allergyWarningTitle = 'Peringatan alergi';
  static const String allergyUnknownTitle = 'Alergi belum diketahui';
  static const String allergyUnknownMessage =
      'Data alergi pasien belum diisi. Status ini berbeda dari "tidak ada '
      'alergi".';
  static const String allergyNoneTitle = 'Tidak ada alergi yang diketahui';
  static const String priorExaminersTitle = 'Pemeriksa terdahulu';
  static const String priorExaminersEmpty =
      'Belum ada pemeriksa terdahulu untuk pasien ini.';
  static const String historyTitle = 'Riwayat pemeriksaan sebelumnya';
  static const String historyEmpty =
      'Belum ada riwayat pemeriksaan sebelumnya untuk pasien ini.';
  static const String simulatedBiometricTitle =
      'Identifikasi sidik jari (SIMULASI)';
  static const String simulatedBiometricNote =
      'SIMULASI — tidak ada sidik jari asli yang dipindai atau disimpan. '
      'Simulasi hanya memilih pasien demo yang telah dipetakan.';

  /// Mengklasifikasikan teks alergi bebas dari database.
  ///
  /// `NULL` atau teks kosong berarti belum diketahui. Teks yang menyatakan
  /// secara eksplisit tidak ada alergi dibedakan dari alergi yang tercatat.
  static AllergySummary classifyAllergy(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return const AllergySummary(status: AllergyStatus.unknown);
    }
    final normalized = trimmed.toLowerCase();
    final statesNoAllergy =
        normalized.contains('tidak ada alergi') ||
        normalized.contains('belum ada alergi') ||
        normalized == 'tidak ada' ||
        normalized == 'none' ||
        normalized == 'no known allergy';
    if (statesNoAllergy) {
      return AllergySummary(status: AllergyStatus.noneKnown, text: trimmed);
    }
    return AllergySummary(status: AllergyStatus.recorded, text: trimmed);
  }
}
