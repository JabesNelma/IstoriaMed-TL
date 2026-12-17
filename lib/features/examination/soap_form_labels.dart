import '../../app/localization/l10n.dart';
import 'soap_validator.dart';

/// Label tampilan form SOAP sesuai locale aktif.
class SoapFormLabels {
  const SoapFormLabels(this.l10n);

  final AppLocalizations l10n;

  String get sectionTitle => l10n.soapSectionTitle;
  String get stageTitle => l10n.soapStageTitle;
  String get stageNote => l10n.soapStageNote;
  String get subjectiveSection => l10n.soapSectionSubjective;
  String get objectiveSection => l10n.soapSectionObjective;
  String get assessmentSection => l10n.soapSectionAssessment;
  String get planSection => l10n.soapSectionPlan;
  String get assessmentQuickTitle => l10n.soapAssessmentQuickTitle;
  String get assessmentQuickHint => l10n.soapAssessmentQuickHint;
  String get freeDiagnosisLabel => l10n.soapFreeDiagnosisLabel;
  String get freeDiagnosisHint => l10n.soapFreeDiagnosisHint;
  String get planNoteLabel => l10n.soapPlanNoteLabel;
  String get planNoteHint => l10n.soapPlanNoteHint;
  String get prescriptionsTitle => l10n.soapPrescriptionsTitle;
  String get prescriptionsEmptyNote => l10n.soapPrescriptionsEmptyNote;
  String get prescriptionItemTitle => l10n.soapPrescriptionItemTitle;
  String get medicineNameLabel => l10n.soapMedicineNameLabel;
  String get dosageLabel => l10n.soapDosageLabel;
  String get frequencyLabel => l10n.soapFrequencyLabel;
  String get durationLabel => l10n.soapDurationLabel;
  String get reminderTimesLabel => l10n.soapReminderTimesLabel;
  String get reminderTimesHint => l10n.soapReminderTimesHint;
  String get addPrescription => l10n.soapAddPrescription;
  String get removePrescription => l10n.soapRemovePrescription;
  String get nextCheckupLabel => l10n.soapNextCheckupLabel;
  String get nextCheckupHint => l10n.soapNextCheckupHint;
  String get pickNextCheckup => l10n.soapPickNextCheckup;
  String get invalidNextCheckupFormat => l10n.validationDateFormatCheckup;
  String get appointmentSection => l10n.soapAppointmentSection;
  String get roleRestrictedTitle => l10n.soapRoleRestrictedTitle;
  String get roleRestrictedMessage => l10n.soapRoleRestrictedMessage;
  String get summaryDiagnosis => l10n.soapSummaryDiagnosis;
  String get summaryPlanNote => l10n.soapSummaryPlanNote;
  String get summaryPrescriptions => l10n.soapSummaryPrescriptions;
  String get summaryPrescriptionEmpty => l10n.soapSummaryPrescriptionEmpty;
  String get summaryNextCheckup => l10n.soapSummaryNextCheckup;
  String get complaintLabel => l10n.soapComplaintLabel;
  String get complaintHint => l10n.soapComplaintHint;
  String get complaintDetailLabel => l10n.soapComplaintDetailLabel;
  String get systolicLabel => l10n.soapSystolicLabel;
  String get diastolicLabel => l10n.soapDiastolicLabel;
  String get temperatureLabel => l10n.soapTemperatureLabel;
  String get weightLabel => l10n.soapWeightLabel;
  String get pulseLabel => l10n.soapPulseLabel;
  String get optionalHint => l10n.soapOptionalHint;
  String get vitalsNote => l10n.soapVitalsNote;
  String get submitButton => l10n.soapSubmitButton;
  String get validatedTitle => l10n.soapValidatedTitle;
  String get validatedStageNote => l10n.soapValidatedStageNote;
  String get saveButton => l10n.soapSaveButton;
  String get savingButton => l10n.soapSavingButton;
  String get saveSuccess => l10n.soapSaveSuccess;
  String get saveImmutableNote => l10n.soapSaveImmutableNote;
  String get saveError => l10n.soapSaveError;
  String get notAvailableForRole => l10n.notFilled;
  String get notFilled => l10n.notFilled;
  String get extremeDialogTitle => l10n.soapExtremeDialogTitle;
  String get extremeDialogMessage => l10n.soapExtremeDialogMessage;
  String get extremeCancel => l10n.soapExtremeCancel;
  String get extremeConfirm => l10n.soapExtremeConfirm;

  String fieldName(SoapVitalField field) {
    return switch (field) {
      SoapVitalField.systolic => l10n.soapFieldSystolic,
      SoapVitalField.diastolic => l10n.soapFieldDiastolic,
      SoapVitalField.temperature => l10n.soapFieldTemperature,
      SoapVitalField.weight => l10n.soapFieldWeight,
      SoapVitalField.pulse => l10n.soapFieldPulse,
    };
  }

  String unit(SoapVitalField field) {
    return switch (field) {
      SoapVitalField.systolic => l10n.unitBloodPressure,
      SoapVitalField.diastolic => l10n.unitBloodPressure,
      SoapVitalField.temperature => l10n.unitTemperature,
      SoapVitalField.weight => l10n.unitWeight,
      SoapVitalField.pulse => l10n.unitPulse,
    };
  }

  String extremeWarning(SoapExtremeWarning warning) {
    return l10n.soapExtremeWarning(
      fieldName(warning.field),
      formatNumber(warning.value),
      unit(warning.field),
      formatNumber(warning.minAllowed),
      formatNumber(warning.maxAllowed),
    );
  }

  String systolic(int? value) {
    return value == null ? notFilled : '$value ${l10n.unitBloodPressure}';
  }

  String diastolic(int? value) {
    return value == null ? notFilled : '$value ${l10n.unitBloodPressure}';
  }

  String temperature(double? value) {
    return value == null
        ? notFilled
        : '${formatNumber(value)} ${l10n.unitTemperature}';
  }

  String weight(double? value) {
    return value == null
        ? notFilled
        : '${formatNumber(value)} ${l10n.unitWeight}';
  }

  String pulse(int? value) {
    return value == null ? notFilled : '$value ${l10n.unitPulse}';
  }

  String bloodPressure(int? systolic, int? diastolic) {
    if (systolic == null && diastolic == null) {
      return notFilled;
    }
    final systolicText = systolic?.toString() ?? '—';
    final diastolicText = diastolic?.toString() ?? '—';
    return '$systolicText/$diastolicText ${l10n.unitBloodPressure}';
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
