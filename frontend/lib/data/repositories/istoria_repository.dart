import '../models/istoria_entry.dart';
import '../models/prescription.dart';
import 'base_repository.dart';
import 'medical_record_repository.dart';
import 'prescription_repository.dart';

/// Repository read-only untuk timeline Istoria pribadi pasien aktif.
///
/// Seluruh query difilter dengan `patient_id` yang diberikan sehingga data
/// pasien lain tidak pernah ikut terambil. Urutan pemeriksaan selalu dari
/// yang terbaru ke yang terlama.
class IstoriaRepository extends BaseRepository {
  IstoriaRepository(super.database);

  Future<List<IstoriaEntry>> loadTimelineForPatient(String patientId) async {
    final records = await MedicalRecordRepository(
      database,
    ).listByPatient(patientId);
    if (records.isEmpty) {
      return const <IstoriaEntry>[];
    }

    final prescriptions = await PrescriptionRepository(
      database,
    ).listByPatient(patientId);
    final prescriptionsByRecord = <String, List<Prescription>>{};
    for (final prescription in prescriptions) {
      prescriptionsByRecord
          .putIfAbsent(prescription.medicalRecordId, () => <Prescription>[])
          .add(prescription);
    }

    final entries = <IstoriaEntry>[];
    for (final record in records) {
      if (record.patientId != patientId) {
        continue;
      }
      final related = prescriptionsByRecord[record.id] ?? <Prescription>[];
      related.sort(_comparePrescriptions);
      entries.add(
        IstoriaEntry(
          record: record,
          prescriptions: List<Prescription>.unmodifiable(related),
        ),
      );
    }
    entries.sort(_compareEntriesNewestFirst);
    return List<IstoriaEntry>.unmodifiable(entries);
  }

  static int _compareEntriesNewestFirst(IstoriaEntry a, IstoriaEntry b) {
    final byCreated = b.record.createdAt.compareTo(a.record.createdAt);
    if (byCreated != 0) {
      return byCreated;
    }
    return a.record.id.compareTo(b.record.id);
  }

  static int _comparePrescriptions(Prescription a, Prescription b) {
    final byCreated = a.createdAt.compareTo(b.createdAt);
    if (byCreated != 0) {
      return byCreated;
    }
    return a.id.compareTo(b.id);
  }
}
