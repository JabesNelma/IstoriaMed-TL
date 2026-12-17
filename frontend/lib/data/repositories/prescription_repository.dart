import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../sync/sync_outbox.dart';
import '../models/prescription.dart';
import 'base_repository.dart';

/// Repository untuk tabel `prescriptions`.
class PrescriptionRepository extends BaseRepository {
  PrescriptionRepository(super.database);

  Future<void> insert(Prescription prescription) async {
    await transaction((txn) async {
      final map = prescription.toMap()
        ..['client_id'] = prescription.id
        ..['sync_status'] = SyncStatus.pending.dbValue
        ..['updated_at'] = DateCodec.formatTimestamp(prescription.createdAt);
      await txn.insert(
        DatabaseSchema.prescriptionsTable,
        map,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.prescriptions,
        clientId: prescription.id,
        updatedAt: prescription.createdAt,
      );
    });
    database.notifyLocalWrite();
  }

  Future<Prescription?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.prescriptionsTable,
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Prescription.fromMap(rows.first);
  }

  Future<List<Prescription>> listByMedicalRecord(String medicalRecordId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.prescriptionsTable,
      where: 'medical_record_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[medicalRecordId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(Prescription.fromMap).toList(growable: false);
  }

  Future<List<Prescription>> listByPatient(String patientId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.prescriptionsTable,
      where: 'patient_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[patientId],
      orderBy: 'start_date DESC, created_at DESC',
    );
    return rows.map(Prescription.fromMap).toList(growable: false);
  }
}
