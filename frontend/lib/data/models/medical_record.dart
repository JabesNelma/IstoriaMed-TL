import '../../core/utils/date_codec.dart';
import 'enums.dart';
import 'mapping_helpers.dart';

/// Model typed untuk baris tabel `medical_records`.
///
/// Metadata audit (`examinerId`, `examinerName`, `examinerRole`,
/// `facilityName`, `createdAt`) merupakan snapshot yang tidak boleh diubah
/// melalui UI.
class MedicalRecord {
  MedicalRecord({
    required this.id,
    required this.patientId,
    required this.examinerId,
    required this.examinerName,
    required this.examinerRole,
    required this.facilityName,
    required this.subjective,
    this.bloodPressureSystolic,
    this.bloodPressureDiastolic,
    this.temperature,
    this.weight,
    this.pulse,
    this.assessmentDiagnosis,
    this.treatmentPlan,
    this.nextCheckupDate,
    required this.createdAt,
    this.syncStatus = SyncStatus.synced,
  }) {
    if (!examinerRole.isMedicalStaff) {
      throw ArgumentError.value(
        examinerRole,
        'examinerRole',
        'Pemeriksa harus dokter, perawat, atau bidan',
      );
    }
  }

  final String id;
  final String patientId;
  final String examinerId;
  final String examinerName;
  final UserRole examinerRole;
  final String facilityName;
  final String subjective;
  final int? bloodPressureSystolic;
  final int? bloodPressureDiastolic;
  final double? temperature;
  final double? weight;
  final int? pulse;
  final String? assessmentDiagnosis;
  final String? treatmentPlan;
  final DateTime? nextCheckupDate;
  final DateTime createdAt;
  final SyncStatus syncStatus;

  factory MedicalRecord.fromMap(Map<String, Object?> row) {
    return MedicalRecord(
      id: requireString(row, 'id'),
      patientId: requireString(row, 'patient_id'),
      examinerId: requireString(row, 'examiner_id'),
      examinerName: requireString(row, 'examiner_name'),
      examinerRole: UserRole.parse(requireString(row, 'examiner_role')),
      facilityName: requireString(row, 'facility_name'),
      subjective: requireString(row, 'subjective'),
      bloodPressureSystolic: optionalInt(row, 'blood_pressure_systolic'),
      bloodPressureDiastolic: optionalInt(row, 'blood_pressure_diastolic'),
      temperature: optionalDouble(row, 'temperature'),
      weight: optionalDouble(row, 'weight'),
      pulse: optionalInt(row, 'pulse'),
      assessmentDiagnosis: optionalString(row, 'assessment_diagnosis'),
      treatmentPlan: optionalString(row, 'treatment_plan'),
      nextCheckupDate: DateCodec.parseDateOnly(
        optionalString(row, 'next_checkup_date'),
      ),
      createdAt: DateCodec.parseTimestamp(requireString(row, 'created_at'))!,
      syncStatus: SyncStatus.parse(optionalString(row, 'sync_status')),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'patient_id': patientId,
      'examiner_id': examinerId,
      'examiner_name': examinerName,
      'examiner_role': examinerRole.dbValue,
      'facility_name': facilityName,
      'subjective': subjective,
      'blood_pressure_systolic': bloodPressureSystolic,
      'blood_pressure_diastolic': bloodPressureDiastolic,
      'temperature': temperature,
      'weight': weight,
      'pulse': pulse,
      'assessment_diagnosis': assessmentDiagnosis,
      'treatment_plan': treatmentPlan,
      'next_checkup_date': DateCodec.formatDateOnly(nextCheckupDate),
      'created_at': DateCodec.formatTimestamp(createdAt),
    };
  }
}
