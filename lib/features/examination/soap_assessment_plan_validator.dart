import '../../core/policy/role_policy.dart';
import '../../core/utils/date_codec.dart';
import '../../data/models/enums.dart';

/// Input mentah satu item resep pada bagian Plan form SOAP.
class SoapPrescriptionInput {
  const SoapPrescriptionInput({
    required this.medicineName,
    required this.dosage,
    required this.frequencyText,
    required this.durationText,
    required this.reminderTimesText,
  });

  final String medicineName;
  final String dosage;
  final String frequencyText;
  final String durationText;
  final String reminderTimesText;

  bool get isBlank =>
      medicineName.trim().isEmpty &&
      dosage.trim().isEmpty &&
      frequencyText.trim().isEmpty &&
      durationText.trim().isEmpty &&
      reminderTimesText.trim().isEmpty;
}

/// Error per field pada satu item resep.
class SoapPrescriptionErrors {
  const SoapPrescriptionErrors({
    this.medicineNameError,
    this.dosageError,
    this.frequencyError,
    this.durationError,
    this.reminderTimesError,
  });

  final String? medicineNameError;
  final String? dosageError;
  final String? frequencyError;
  final String? durationError;
  final String? reminderTimesError;

  bool get hasErrors =>
      medicineNameError != null ||
      dosageError != null ||
      frequencyError != null ||
      durationError != null ||
      reminderTimesError != null;
}

/// Item resep tervalidasi yang siap diteruskan ke tahap penyimpanan.
class SoapPrescriptionDraft {
  const SoapPrescriptionDraft({
    required this.medicineName,
    required this.dosage,
    required this.frequencyPerDay,
    required this.durationDays,
    required this.reminderTimes,
  });

  final String medicineName;
  final String dosage;
  final int frequencyPerDay;
  final int durationDays;
  final List<String> reminderTimes;
}

/// Hasil validasi satu item resep.
class SoapPrescriptionValidation {
  const SoapPrescriptionValidation({
    required this.errors,
    this.data,
    this.isBlank = false,
  });

  final SoapPrescriptionErrors errors;
  final SoapPrescriptionDraft? data;
  final bool isBlank;

  bool get isValid => !errors.hasErrors && (isBlank || data != null);
}

/// Data bagian Assessment dan Plan yang sudah tervalidasi.
///
/// Untuk perawat/bidan, [assessmentDiagnosis], [treatmentPlan],
/// [prescriptions], dan [nextCheckupDate] selalu `null`/kosong karena role
/// tersebut tidak memiliki capability menulis A/P.
class SoapAssessmentPlanData {
  const SoapAssessmentPlanData({
    this.assessmentDiagnosis,
    this.treatmentPlan,
    this.prescriptions = const <SoapPrescriptionDraft>[],
    this.nextCheckupDate,
  });

  final String? assessmentDiagnosis;
  final String? treatmentPlan;
  final List<SoapPrescriptionDraft> prescriptions;
  final DateTime? nextCheckupDate;

  bool get isEmpty =>
      assessmentDiagnosis == null &&
      treatmentPlan == null &&
      prescriptions.isEmpty &&
      nextCheckupDate == null;
}

/// Hasil validasi form SOAP tahap 2 (Assessment dan Plan).
class SoapAssessmentPlanValidationResult {
  const SoapAssessmentPlanValidationResult({
    this.quickDiagnosisError,
    this.prescriptionValidations = const <SoapPrescriptionValidation>[],
    this.nextCheckupDateError,
    this.data,
  });

  final String? quickDiagnosisError;
  final List<SoapPrescriptionValidation> prescriptionValidations;
  final String? nextCheckupDateError;
  final SoapAssessmentPlanData? data;

  bool get hasErrors =>
      quickDiagnosisError != null ||
      nextCheckupDateError != null ||
      prescriptionValidations.any((item) => item.errors.hasErrors);

  bool get isValid => !hasErrors && data != null;
}

/// Validasi input SOAP tahap 2: Assessment dan Plan berdasarkan role.
///
/// - Dokter dapat mengisi diagnosis cepat/bebas, catatan rencana, resep, dan
///   tanggal kontrol.
/// - Perawat/bidan tidak memiliki capability menulis A/P; seluruh input A/P
///   diabaikan dan hasilnya kosong meskipun validator dipanggil langsung.
/// - Frekuensi per hari dan durasi hari resep wajib bilangan bulat positif.
/// - Tanggal kontrol tidak boleh lebih awal dari tanggal pemeriksaan.
abstract final class SoapAssessmentPlanValidator {
  /// Pilihan diagnosis cepat sesuai `docs/PRD.md` bagian 6.7.
  static const List<String> quickDiagnoses = <String>[
    'ISPA',
    'Malaria',
    'TB',
    'Hipertensi',
    'Diabetes',
    'Diare',
    'Demam Berdarah',
  ];

  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  static const String _invalidNumberMessage = 'Masukkan angka yang valid';
  static const String _negativeMessage = 'Nilai tidak boleh negatif';
  static const String _notPositiveMessage = 'Nilai harus lebih dari 0';
  static const String _wholeNumberMessage = 'Harus berupa bilangan bulat';

  static SoapAssessmentPlanValidationResult validate({
    required UserRole role,
    required String quickDiagnosis,
    required String freeDiagnosisText,
    required String treatmentPlanText,
    required List<SoapPrescriptionInput> prescriptions,
    required String nextCheckupDateText,
    required DateTime examinationDate,
  }) {
    var diagnosis = _normalize(quickDiagnosis);
    String? quickDiagnosisError;
    if (diagnosis != null && !quickDiagnoses.contains(diagnosis)) {
      quickDiagnosisError = 'Pilihan diagnosis cepat tidak dikenal';
      diagnosis = null;
    }

    final freeDiagnosis = _normalize(freeDiagnosisText);
    final planNote = _normalize(treatmentPlanText);

    String? nextCheckupDateError;
    DateTime? nextCheckupDate;
    final rawCheckupDate = nextCheckupDateText.trim();
    if (rawCheckupDate.isNotEmpty) {
      try {
        final parsed = DateCodec.parseDateOnly(rawCheckupDate);
        if (parsed == null) {
          nextCheckupDateError = 'Tanggal kontrol tidak valid';
        } else if (_isBeforeDay(parsed, examinationDate)) {
          nextCheckupDateError =
              'Tanggal kontrol tidak boleh lebih awal dari tanggal pemeriksaan';
        } else {
          nextCheckupDate = parsed;
        }
      } on FormatException {
        nextCheckupDateError =
            'Format tanggal harus YYYY-MM-DD (cth: 2026-12-31)';
      }
    }

    final allPrescriptionValidations = <SoapPrescriptionValidation>[
      for (final input in prescriptions) _validatePrescription(input),
    ];

    final canEditAssessment = RolePolicy.can(
      role,
      AppCapability.editSoapAssessment,
    );
    final canEditPlan = RolePolicy.can(role, AppCapability.editSoapPlan);
    final canPrescribe = RolePolicy.can(
      role,
      AppCapability.prescribeMedication,
    );
    final canSetCheckup = RolePolicy.can(
      role,
      AppCapability.setNextCheckupDate,
    );

    final String? resolvedDiagnosis;
    if (canEditAssessment) {
      if (diagnosis != null && freeDiagnosis != null) {
        resolvedDiagnosis = '$diagnosis; $freeDiagnosis';
      } else {
        resolvedDiagnosis = freeDiagnosis ?? diagnosis;
      }
    } else {
      resolvedDiagnosis = null;
      quickDiagnosisError = null;
    }

    final effectivePlanNote = canEditPlan ? planNote : null;
    final effectivePrescriptionValidations = canPrescribe
        ? allPrescriptionValidations
        : const <SoapPrescriptionValidation>[];
    final effectivePrescriptions = canPrescribe
        ? allPrescriptionValidations
              .where((item) => !item.isBlank)
              .map((item) => item.data)
              .whereType<SoapPrescriptionDraft>()
              .toList(growable: false)
        : const <SoapPrescriptionDraft>[];
    final effectiveCheckupDate = canSetCheckup ? nextCheckupDate : null;
    final effectiveCheckupError = canSetCheckup ? nextCheckupDateError : null;

    final hasErrors =
        quickDiagnosisError != null ||
        effectiveCheckupError != null ||
        effectivePrescriptionValidations.any((item) => item.errors.hasErrors);

    final data = hasErrors
        ? null
        : SoapAssessmentPlanData(
            assessmentDiagnosis: resolvedDiagnosis,
            treatmentPlan: effectivePlanNote,
            prescriptions: effectivePrescriptions,
            nextCheckupDate: effectiveCheckupDate,
          );

    return SoapAssessmentPlanValidationResult(
      quickDiagnosisError: quickDiagnosisError,
      prescriptionValidations: List<SoapPrescriptionValidation>.unmodifiable(
        effectivePrescriptionValidations,
      ),
      nextCheckupDateError: effectiveCheckupError,
      data: data,
    );
  }

  static SoapPrescriptionValidation _validatePrescription(
    SoapPrescriptionInput input,
  ) {
    if (input.isBlank) {
      return const SoapPrescriptionValidation(
        errors: SoapPrescriptionErrors(),
        isBlank: true,
      );
    }

    final medicineName = input.medicineName.trim();
    final dosage = input.dosage.trim();
    final medicineNameError = medicineName.isEmpty
        ? 'Nama obat wajib diisi'
        : null;
    final dosageError = dosage.isEmpty
        ? 'Dosis/aturan pakai wajib diisi'
        : null;

    final frequency = _parsePositiveInt(
      input.frequencyText,
      emptyMessage: 'Frekuensi per hari wajib diisi',
    );
    final duration = _parsePositiveInt(
      input.durationText,
      emptyMessage: 'Durasi hari wajib diisi',
    );

    final reminderTimes = <String>[];
    String? reminderTimesError;
    final rawTimes = input.reminderTimesText.trim();
    if (rawTimes.isNotEmpty) {
      for (final raw in rawTimes.split(',')) {
        final time = raw.trim();
        if (time.isEmpty) {
          continue;
        }
        if (!_timePattern.hasMatch(time)) {
          reminderTimesError =
              'Waktu pengingat harus berformat HH:mm (cth: 08:00, 20:00)';
          break;
        }
        if (!reminderTimes.contains(time)) {
          reminderTimes.add(time);
        }
      }
    }

    final errors = SoapPrescriptionErrors(
      medicineNameError: medicineNameError,
      dosageError: dosageError,
      frequencyError: frequency.error,
      durationError: duration.error,
      reminderTimesError: reminderTimesError,
    );

    if (errors.hasErrors) {
      return SoapPrescriptionValidation(errors: errors);
    }

    return SoapPrescriptionValidation(
      errors: errors,
      data: SoapPrescriptionDraft(
        medicineName: medicineName,
        dosage: dosage,
        frequencyPerDay: frequency.value!,
        durationDays: duration.value!,
        reminderTimes: List<String>.unmodifiable(reminderTimes),
      ),
    );
  }

  static _ParsedInt _parsePositiveInt(
    String raw, {
    required String emptyMessage,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return _ParsedInt(error: emptyMessage);
    }
    final value = num.tryParse(trimmed);
    if (value == null || value.isNaN || value.isInfinite) {
      return const _ParsedInt(error: _invalidNumberMessage);
    }
    if (value < 0) {
      return const _ParsedInt(error: _negativeMessage);
    }
    if (value == 0) {
      return const _ParsedInt(error: _notPositiveMessage);
    }
    if (value != value.roundToDouble()) {
      return const _ParsedInt(error: _wholeNumberMessage);
    }
    return _ParsedInt(value: value.toInt());
  }

  static bool _isBeforeDay(DateTime candidate, DateTime reference) {
    final candidateDay = DateTime(
      candidate.year,
      candidate.month,
      candidate.day,
    );
    final referenceDay = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    return candidateDay.isBefore(referenceDay);
  }

  static String? _normalize(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _ParsedInt {
  const _ParsedInt({this.value, this.error});

  final int? value;
  final String? error;
}
