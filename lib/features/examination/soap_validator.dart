import 'soap_assessment_plan_validator.dart';

/// Field tanda vital pada bagian Objective form SOAP.
enum SoapVitalField { systolic, diastolic, temperature, weight, pulse }

/// Peringatan nilai ekstrem yang memerlukan konfirmasi pengguna.
///
/// Nilai tetap disimpan apa adanya (tidak dikoreksi otomatis); pengguna hanya
/// diminta mengonfirmasi bahwa nilai tersebut memang disengaja.
class SoapExtremeWarning {
  const SoapExtremeWarning({
    required this.field,
    required this.value,
    required this.minAllowed,
    required this.maxAllowed,
  });

  final SoapVitalField field;
  final num value;
  final num minAllowed;
  final num maxAllowed;
}

/// Data SOAP tahap 1 yang sudah tervalidasi dan diparsing.
class SoapSubjectiveObjectiveData {
  const SoapSubjectiveObjectiveData({
    required this.subjective,
    required this.subjectiveDetail,
    required this.bloodPressureSystolic,
    required this.bloodPressureDiastolic,
    required this.temperature,
    required this.weight,
    required this.pulse,
  });

  final String subjective;
  final String? subjectiveDetail;
  final int? bloodPressureSystolic;
  final int? bloodPressureDiastolic;
  final double? temperature;
  final double? weight;
  final int? pulse;

  /// Gabungan keluhan utama dan deskripsi tambahan untuk kolom `subjective`.
  String get combinedSubjective {
    final detail = subjectiveDetail;
    if (detail == null) {
      return subjective;
    }
    return '$subjective\n\n$detail';
  }
}

/// Data form SOAP lengkap (tahap 1 + tahap 2) yang sudah tervalidasi.
class SoapFormData {
  const SoapFormData({
    required this.subjectiveObjective,
    required this.assessmentPlan,
  });

  final SoapSubjectiveObjectiveData subjectiveObjective;
  final SoapAssessmentPlanData assessmentPlan;
}

/// Hasil validasi form SOAP tahap 1.
class SoapValidationResult {
  const SoapValidationResult({
    this.subjectiveError,
    this.systolicError,
    this.diastolicError,
    this.temperatureError,
    this.weightError,
    this.pulseError,
    this.data,
    this.extremeWarnings = const <SoapExtremeWarning>[],
  });

  final String? subjectiveError;
  final String? systolicError;
  final String? diastolicError;
  final String? temperatureError;
  final String? weightError;
  final String? pulseError;
  final SoapSubjectiveObjectiveData? data;

  final List<SoapExtremeWarning> extremeWarnings;

  bool get hasErrors =>
      subjectiveError != null ||
      systolicError != null ||
      diastolicError != null ||
      temperatureError != null ||
      weightError != null ||
      pulseError != null;

  bool get isValid => !hasErrors && data != null;

  bool get requiresExtremeConfirmation => isValid && extremeWarnings.isNotEmpty;
}

/// Validasi input SOAP tahap 1 (Subjective dan Objective).
///
/// Validasi ini mencegah data rusak (keluhan kosong, nilai non-numerik,
/// negatif/nol, bukan bilangan bulat untuk tekanan darah/denyut nadi) dan
/// menandai nilai ekstrem untuk dikonfirmasi pengguna, bukan membuat penilaian
/// klinis atau mengoreksi nilai secara otomatis.
abstract final class SoapValidator {
  static const int systolicMinPlausible = 60;
  static const int systolicMaxPlausible = 250;
  static const int diastolicMinPlausible = 30;
  static const int diastolicMaxPlausible = 150;
  static const double temperatureMinPlausible = 32.0;
  static const double temperatureMaxPlausible = 43.0;
  static const double weightMinPlausible = 1.0;
  static const double weightMaxPlausible = 300.0;
  static const int pulseMinPlausible = 30;
  static const int pulseMaxPlausible = 220;

  static const String _invalidNumberMessage = 'Masukkan angka yang valid';
  static const String _negativeMessage = 'Nilai tidak boleh negatif';
  static const String _notPositiveMessage = 'Nilai harus lebih dari 0';
  static const String _wholeNumberMessage = 'Harus berupa bilangan bulat';

  static SoapValidationResult validate({
    required String subjectiveText,
    required String subjectiveDetailText,
    required String systolicText,
    required String diastolicText,
    required String temperatureText,
    required String weightText,
    required String pulseText,
  }) {
    final subjective = subjectiveText.trim();
    final subjectiveError = subjective.isEmpty
        ? 'Keluhan utama wajib diisi'
        : null;
    final detail = subjectiveDetailText.trim();

    final systolic = _parsePositiveInt(systolicText);
    final diastolic = _parsePositiveInt(diastolicText);
    final temperature = _parsePositiveDouble(temperatureText);
    final weight = _parsePositiveDouble(weightText);
    final pulse = _parsePositiveInt(pulseText);

    final hasErrors =
        subjectiveError != null ||
        systolic.error != null ||
        diastolic.error != null ||
        temperature.error != null ||
        weight.error != null ||
        pulse.error != null;

    final data = hasErrors
        ? null
        : SoapSubjectiveObjectiveData(
            subjective: subjective,
            subjectiveDetail: detail.isEmpty ? null : detail,
            bloodPressureSystolic: systolic.value?.toInt(),
            bloodPressureDiastolic: diastolic.value?.toInt(),
            temperature: temperature.value?.toDouble(),
            weight: weight.value?.toDouble(),
            pulse: pulse.value?.toInt(),
          );

    final warnings = <SoapExtremeWarning>[];
    if (data != null) {
      _collectExtremeWarning(
        warnings,
        SoapVitalField.systolic,
        data.bloodPressureSystolic,
        systolicMinPlausible,
        systolicMaxPlausible,
      );
      _collectExtremeWarning(
        warnings,
        SoapVitalField.diastolic,
        data.bloodPressureDiastolic,
        diastolicMinPlausible,
        diastolicMaxPlausible,
      );
      _collectExtremeWarning(
        warnings,
        SoapVitalField.temperature,
        data.temperature,
        temperatureMinPlausible,
        temperatureMaxPlausible,
      );
      _collectExtremeWarning(
        warnings,
        SoapVitalField.weight,
        data.weight,
        weightMinPlausible,
        weightMaxPlausible,
      );
      _collectExtremeWarning(
        warnings,
        SoapVitalField.pulse,
        data.pulse,
        pulseMinPlausible,
        pulseMaxPlausible,
      );
    }

    return SoapValidationResult(
      subjectiveError: subjectiveError,
      systolicError: systolic.error,
      diastolicError: diastolic.error,
      temperatureError: temperature.error,
      weightError: weight.error,
      pulseError: pulse.error,
      data: data,
      extremeWarnings: List<SoapExtremeWarning>.unmodifiable(warnings),
    );
  }

  static void _collectExtremeWarning(
    List<SoapExtremeWarning> warnings,
    SoapVitalField field,
    num? value,
    num minAllowed,
    num maxAllowed,
  ) {
    if (value == null) {
      return;
    }
    if (value < minAllowed || value > maxAllowed) {
      warnings.add(
        SoapExtremeWarning(
          field: field,
          value: value,
          minAllowed: minAllowed,
          maxAllowed: maxAllowed,
        ),
      );
    }
  }

  static _ParsedNumber _parsePositiveInt(String raw) {
    final parsed = _parseNumber(raw);
    if (parsed.error != null || parsed.value == null) {
      return parsed;
    }
    final value = parsed.value!;
    if (value != value.roundToDouble()) {
      return const _ParsedNumber(error: _wholeNumberMessage);
    }
    return _ParsedNumber(value: value);
  }

  static _ParsedNumber _parsePositiveDouble(String raw) {
    return _parseNumber(raw);
  }

  static _ParsedNumber _parseNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const _ParsedNumber();
    }
    final normalized = trimmed.replaceAll(',', '.');
    final value = num.tryParse(normalized);
    if (value == null || value.isNaN || value.isInfinite) {
      return const _ParsedNumber(error: _invalidNumberMessage);
    }
    if (value < 0) {
      return const _ParsedNumber(error: _negativeMessage);
    }
    if (value == 0) {
      return const _ParsedNumber(error: _notPositiveMessage);
    }
    return _ParsedNumber(value: value);
  }
}

class _ParsedNumber {
  const _ParsedNumber({this.value, this.error});

  final num? value;
  final String? error;
}
