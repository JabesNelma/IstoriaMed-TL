import 'medical_record.dart';
import 'prescription.dart';

/// Satu item timeline Istoria: pemeriksaan beserta resep terkaitnya.
///
/// Bersifat read-only; tidak ada method untuk mengubah metadata atau
/// menghapus pemeriksaan.
class IstoriaEntry {
  IstoriaEntry({
    required this.record,
    required List<Prescription> prescriptions,
  }) : prescriptions = List<Prescription>.unmodifiable(prescriptions);

  final MedicalRecord record;
  final List<Prescription> prescriptions;
}
