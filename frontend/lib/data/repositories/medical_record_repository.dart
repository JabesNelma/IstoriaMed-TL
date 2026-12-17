import 'package:sqflite/sqflite.dart';

import '../../core/policy/role_policy.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';
import '../models/consultation_entry.dart';
import '../models/enums.dart';
import '../models/medical_record.dart';
import '../models/mapping_helpers.dart';
import '../models/user.dart';
import '../sync/sync_outbox.dart';
import 'base_repository.dart';

/// Repository untuk `medical_records`.
///
/// Repository ini sengaja tidak menyediakan method update atau delete agar
/// catatan pemeriksaan bersifat append-only. Metadata audit diambil dari akun
/// pemeriksa yang diberikan, bukan dari input form.
class MedicalRecordRepository extends BaseRepository {
  MedicalRecordRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<MedicalRecord> createExamination({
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

    final record = MedicalRecord(
      id: id ?? generateUuidV4(),
      patientId: patient.id,
      examinerId: examiner.id,
      examinerName: examiner.fullName,
      examinerRole: examiner.role,
      facilityName: facilityName,
      subjective: subjective,
      bloodPressureSystolic: bloodPressureSystolic,
      bloodPressureDiastolic: bloodPressureDiastolic,
      temperature: temperature,
      weight: weight,
      pulse: pulse,
      assessmentDiagnosis: assessmentDiagnosis,
      treatmentPlan: treatmentPlan,
      nextCheckupDate: nextCheckupDate,
      createdAt: (createdAt ?? _clock()).toUtc(),
      syncStatus: SyncStatus.pending,
    );

    await transaction((txn) async {
      final map = record.toMap()
        ..['client_id'] = record.id
        ..['sync_status'] = SyncStatus.pending.dbValue
        ..['updated_at'] = DateCodec.formatTimestamp(record.createdAt);
      await txn.insert(
        DatabaseSchema.medicalRecordsTable,
        map,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.medicalRecords,
        clientId: record.id,
        updatedAt: record.createdAt,
      );
    });
    database.notifyLocalWrite();
    return record;
  }

  Future<MedicalRecord?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.medicalRecordsTable,
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return MedicalRecord.fromMap(rows.first);
  }

  Future<List<MedicalRecord>> listByPatient(String patientId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.medicalRecordsTable,
      where: 'patient_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[patientId],
      // Indeks `idx_records_patient_created` sudah mengurutkan `created_at
      // DESC`; tie-break `id` dilakukan di Dart agar query tidak memakai
      // temp B-tree tambahan.
      orderBy: 'created_at DESC',
    );
    return _sortedNewestFirst(rows);
  }

  /// Daftar konsultasi yang `created_at`-nya jatuh pada tanggal lokal [day]
  /// beserta nama pasien. Hanya untuk tampilan read-only admin.
  Future<List<ConsultationEntry>> listConsultationsOnLocalDay(
    DateTime day,
  ) async {
    final startLocal = DateTime(day.year, day.month, day.day);
    final endLocal = startLocal.add(const Duration(days: 1));
    final db = await this.db;
    final rows = await db.rawQuery(
      '''
SELECT m.*, u.full_name AS patient_full_name
FROM ${DatabaseSchema.medicalRecordsTable} m
INNER JOIN ${DatabaseSchema.usersTable} u ON u.id = m.patient_id
WHERE m.deleted_at IS NULL AND m.created_at >= ? AND m.created_at < ?
ORDER BY m.created_at DESC, m.id ASC
''',
      <Object?>[
        DateCodec.formatTimestamp(startLocal.toUtc()),
        DateCodec.formatTimestamp(endLocal.toUtc()),
      ],
    );
    return rows
        .map(
          (row) => ConsultationEntry(
            record: MedicalRecord.fromMap(row),
            patientName: requireString(row, 'patient_full_name'),
          ),
        )
        .toList(growable: false);
  }

  Future<List<MedicalRecord>> listByExaminer(String examinerId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.medicalRecordsTable,
      where: 'examiner_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[examinerId],
      orderBy: 'created_at DESC',
    );
    return _sortedNewestFirst(rows);
  }

  static List<MedicalRecord> _sortedNewestFirst(
    List<Map<String, Object?>> rows,
  ) {
    final records = rows.map(MedicalRecord.fromMap).toList(growable: false);
    if (records.length < 2) {
      return records;
    }
    final sorted = records.toList();
    sorted.sort((a, b) {
      final byCreated = b.createdAt.compareTo(a.createdAt);
      if (byCreated != 0) {
        return byCreated;
      }
      return a.id.compareTo(b.id);
    });
    return List<MedicalRecord>.unmodifiable(sorted);
  }

  /// Menolak perubahan metadata audit maupun isi pemeriksaan.
  ///
  /// Fase 1 menetapkan tidak ada edit pemeriksaan; method ini sengaja
  /// tersedia untuk menguji kebijakan repository secara eksplisit.
  Future<MedicalRecord> update(MedicalRecord record) async {
    throw UnsupportedError(
      'Metadata audit dan catatan pemeriksaan tidak dapat diubah',
    );
  }

  /// Menolak perubahan metadata audit pemeriksaan.
  Future<void> updateAuditMetadata(String id) async {
    throw UnsupportedError('Metadata audit pemeriksaan tidak dapat diubah');
  }

  /// Menolak penghapusan catatan pemeriksaan.
  Future<void> deleteById(String id) async {
    throw UnsupportedError('Catatan pemeriksaan tidak dapat dihapus');
  }
}
