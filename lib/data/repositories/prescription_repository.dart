import 'package:sqflite/sqflite.dart';

import '../database/database_schema.dart';
import '../models/prescription.dart';
import 'base_repository.dart';

/// Repository untuk tabel `prescriptions`.
class PrescriptionRepository extends BaseRepository {
  PrescriptionRepository(super.database);

  Future<void> insert(Prescription prescription) async {
    final db = await this.db;
    await db.insert(
      DatabaseSchema.prescriptionsTable,
      prescription.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<Prescription?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.prescriptionsTable,
      where: 'id = ?',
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
      where: 'medical_record_id = ?',
      whereArgs: <Object?>[medicalRecordId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(Prescription.fromMap).toList(growable: false);
  }

  Future<List<Prescription>> listByPatient(String patientId) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.prescriptionsTable,
      where: 'patient_id = ?',
      whereArgs: <Object?>[patientId],
      orderBy: 'start_date DESC, created_at DESC',
    );
    return rows.map(Prescription.fromMap).toList(growable: false);
  }
}
