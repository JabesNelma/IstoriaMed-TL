import '../../app/localization/l10n.dart';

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

/// Label tampilan ringkasan pra-pemeriksaan sesuai locale aktif.
abstract final class PreExaminationLabels {
  static String sectionTitle(AppLocalizations l10n) => l10n.preExamSectionTitle;
  static String allergyWarningTitle(AppLocalizations l10n) =>
      l10n.preExamAllergyWarningTitle;
  static String allergyUnknownTitle(AppLocalizations l10n) =>
      l10n.preExamAllergyUnknownTitle;
  static String allergyUnknownMessage(AppLocalizations l10n) =>
      l10n.preExamAllergyUnknownMessage;
  static String allergyNoneTitle(AppLocalizations l10n) =>
      l10n.preExamAllergyNoneTitle;
  static String priorExaminersTitle(AppLocalizations l10n) =>
      l10n.preExamPriorExaminersTitle;
  static String priorExaminersEmpty(AppLocalizations l10n) =>
      l10n.preExamPriorExaminersEmpty;
  static String historyTitle(AppLocalizations l10n) => l10n.preExamHistoryTitle;
  static String historyEmpty(AppLocalizations l10n) => l10n.preExamHistoryEmpty;
  static String simulatedBiometricTitle(AppLocalizations l10n) =>
      l10n.simulatedBiometricTitle;
  static String simulatedBiometricNote(AppLocalizations l10n) =>
      l10n.simulatedBiometricNote;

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
