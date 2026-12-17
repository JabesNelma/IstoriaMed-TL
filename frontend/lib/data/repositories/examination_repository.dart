import 'package:sqflite/sqflite.dart';

import '../../core/policy/role_policy.dart';
import '../../core/utils/id_generator.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../models/medical_record.dart';
import '../models/notification.dart';
import '../models/prescription.dart';
import '../models/user.dart';
import '../sync/sync_outbox.dart';
import 'base_repository.dart';
import 'reminder_scheduler.dart';

/// Input satu item resep saat menyimpan pemeriksaan.
///
/// [id] opsional untuk pengujian/import; default dibuat sebagai UUID lokal.
class ExaminationPrescriptionInput {
  const ExaminationPrescriptionInput({
    this.id,
    required this.medicineName,
    required this.dosage,
    required this.frequencyPerDay,
    required this.durationDays,
    this.reminderTimes = const <String>[],
  });

  final String? id;
  final String medicineName;
  final String dosage;
  final int frequencyPerDay;
  final int durationDays;
  final List<String> reminderTimes;
}

/// Hasil penyimpanan atomik satu pemeriksaan.
class SavedExamination {
  const SavedExamination({
    required this.record,
    required this.prescriptions,
    required this.notifications,
  });

  final MedicalRecord record;
  final List<Prescription> prescriptions;
  final List<Notification> notifications;
}

/// Menyimpan pemeriksaan beserta resep dan notifikasi dalam satu transaksi.
///
/// Metadata audit (`examiner_id`, `examiner_name`, `examiner_role`,
/// `facility_name`, `created_at`) selalu diambil dari [examiner] yang
/// merupakan akun aktif tenaga medis, bukan dari input form. Tidak ada method
/// update atau delete untuk pemeriksaan.
class ExaminationRepository extends BaseRepository {
  ExaminationRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<SavedExamination> saveExamination({
    String? id,
    required User patient,
    required User examiner,
    required String subjective,
    int? bloodPressureSystolic,
    int? bloodPressureDiastolic,
    double? temperature,
    double? weight,
    int? pulse,
    String? assessmentDiagnosis,
    String? treatmentPlan,
    DateTime? nextCheckupDate,
    List<ExaminationPrescriptionInput> prescriptions =
        const <ExaminationPrescriptionInput>[],
    DateTime? createdAt,
  }) async {
    if (patient.role != UserRole.patient) {
      throw ArgumentError.value(
        patient.role,
        'patient',
        'Target pemeriksaan harus pengguna dengan role patient',
      );
    }
    if (!examiner.role.isMedicalStaff) {
      throw ArgumentError.value(
        examiner.role,
        'examiner',
        'Pemeriksa harus dokter, perawat, atau bidan',
      );
    }
    if (!RolePolicy.can(examiner.role, AppCapability.createExamination)) {
      throw StateError(
        'Role ${examiner.role.dbValue} tidak boleh membuat pemeriksaan',
      );
    }
    final facilityName = examiner.facilityName;
    if (facilityName == null || facilityName.trim().isEmpty) {
      throw ArgumentError.value(
        facilityName,
        'examiner.facilityName',
        'Fasilitas pemeriksa wajib diisi',
      );
    }
    if (subjective.trim().isEmpty) {
      throw ArgumentError.value(
        subjective,
        'subjective',
        'Keluhan utama wajib diisi',
      );
    }
    if ((assessmentDiagnosis?.trim().isNotEmpty ?? false) &&
        !RolePolicy.can(examiner.role, AppCapability.editSoapAssessment)) {
      throw ArgumentError.value(
        assessmentDiagnosis,
        'assessmentDiagnosis',
        'Role ${examiner.role.dbValue} tidak berwenang mengisi assessment',
      );
    }
    if ((treatmentPlan?.trim().isNotEmpty ?? false) &&
        !RolePolicy.can(examiner.role, AppCapability.editSoapPlan)) {
      throw ArgumentError.value(
        treatmentPlan,
        'treatmentPlan',
        'Role ${examiner.role.dbValue} tidak berwenang mengisi plan',
      );
    }
    if (prescriptions.isNotEmpty &&
        !RolePolicy.can(examiner.role, AppCapability.prescribeMedication)) {
      throw ArgumentError.value(
        prescriptions.length,
        'prescriptions',
        'Role ${examiner.role.dbValue} tidak berwenang membuat resep',
      );
    }
    if (nextCheckupDate != null &&
        !RolePolicy.can(examiner.role, AppCapability.setNextCheckupDate)) {
      throw ArgumentError.value(
        nextCheckupDate,
        'nextCheckupDate',
        'Role ${examiner.role.dbValue} tidak berwenang menentukan kontrol',
      );
    }

    final createdAtUtc = (createdAt ?? _clock()).toUtc();
    final referenceLocal = createdAtUtc.toLocal();
    final examinationDay = DateTime(
      referenceLocal.year,
      referenceLocal.month,
      referenceLocal.day,
    );
    if (nextCheckupDate != null &&
        _isBeforeDay(nextCheckupDate, examinationDay)) {
      throw ArgumentError.value(
        nextCheckupDate,
        'nextCheckupDate',
        'Tanggal kontrol tidak boleh lebih awal dari tanggal pemeriksaan',
      );
    }

    final record = MedicalRecord(
      id: id ?? generateUuidV4(),
      patientId: patient.id,
      examinerId: examiner.id,
      examinerName: examiner.fullName,
      examinerRole: examiner.role,
      facilityName: facilityName,
      subjective: subjective.trim(),
      bloodPressureSystolic: bloodPressureSystolic,
      bloodPressureDiastolic: bloodPressureDiastolic,
      temperature: temperature,
      weight: weight,
      pulse: pulse,
      assessmentDiagnosis: _normalize(assessmentDiagnosis),
      treatmentPlan: _normalize(treatmentPlan),
      nextCheckupDate: nextCheckupDate,
      createdAt: createdAtUtc,
      syncStatus: SyncStatus.pending,
    );

    final prescriptionModels = <Prescription>[];
    for (final input in prescriptions) {
      final medicineName = input.medicineName.trim();
      if (medicineName.isEmpty) {
        throw ArgumentError.value(
          input.medicineName,
          'medicineName',
          'Nama obat wajib diisi',
        );
      }
      final dosage = input.dosage.trim();
      if (dosage.isEmpty) {
        throw ArgumentError.value(
          input.dosage,
          'dosage',
          'Dosis/aturan pakai wajib diisi',
        );
      }
      final reminderTimes = input.reminderTimes.isEmpty
          ? null
          : List<String>.unmodifiable(input.reminderTimes);
      prescriptionModels.add(
        Prescription(
          id: input.id ?? generateUuidV4(),
          medicalRecordId: record.id,
          patientId: patient.id,
          medicineName: medicineName,
          dosage: dosage,
          frequencyPerDay: input.frequencyPerDay,
          durationDays: input.durationDays,
          reminderTimes: reminderTimes,
          startDate: examinationDay,
          createdAt: createdAtUtc,
        ),
      );
    }

    final notifications = <Notification>[];
    final checkupReminder = ReminderScheduler.buildCheckupReminder(
      record,
      createdAtUtc: createdAtUtc,
    );
    if (checkupReminder != null) {
      notifications.add(checkupReminder);
    }
    for (final prescription in prescriptionModels) {
      notifications.addAll(
        ReminderScheduler.buildMedicationReminders(
          prescription,
          today: examinationDay,
          createdAtUtc: createdAtUtc,
        ),
      );
    }

    final timestamp = createdAtUtc.toIso8601String();
    await transaction((txn) async {
      await txn.insert(
        DatabaseSchema.medicalRecordsTable,
        record.toMap()
          ..['client_id'] = record.id
          ..['sync_status'] = SyncStatus.pending.dbValue
          ..['updated_at'] = timestamp,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.medicalRecords,
        clientId: record.id,
        updatedAt: createdAtUtc,
      );
      for (final prescription in prescriptionModels) {
        await txn.insert(
          DatabaseSchema.prescriptionsTable,
          prescription.toMap()
            ..['client_id'] = prescription.id
            ..['sync_status'] = SyncStatus.pending.dbValue
            ..['updated_at'] = timestamp,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
        await enqueueOutbox(
          txn,
          resource: SyncResources.prescriptions,
          clientId: prescription.id,
          updatedAt: createdAtUtc,
        );
      }
      for (final notification in notifications) {
        await txn.insert(
          DatabaseSchema.notificationsTable,
          notification.toMap()
            ..['client_id'] = notification.id
            ..['sync_status'] = SyncStatus.pending.dbValue
            ..['updated_at'] = timestamp,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
        await enqueueOutbox(
          txn,
          resource: SyncResources.notifications,
          clientId: notification.id,
          updatedAt: createdAtUtc,
        );
      }
    });
    database.notifyLocalWrite();
    return SavedExamination(
      record: record,
      prescriptions: List<Prescription>.unmodifiable(prescriptionModels),
      notifications: List<Notification>.unmodifiable(notifications),
    );
  }

  /// Repository tidak menyediakan pembaruan metadata audit maupun catatan
  /// pemeriksaan pada fase 1.
  Future<Never> rejectUpdate() async {
    throw UnsupportedError(
      'Catatan pemeriksaan dan metadata audit tidak dapat diubah',
    );
  }

  /// Repository tidak menyediakan penghapusan pemeriksaan pada fase 1.
  Future<Never> rejectDelete() async {
    throw UnsupportedError('Catatan pemeriksaan tidak dapat dihapus');
  }

  static String? _normalize(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static bool _isBeforeDay(DateTime candidate, DateTime reference) {
    final candidateDay = DateTime(
      candidate.year,
      candidate.month,
      candidate.day,
    );
    return candidateDay.isBefore(reference);
  }
}
