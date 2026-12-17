import 'medical_record.dart';

/// Baris read-only konsultasi untuk halaman admin: rekam medis + nama pasien.
class ConsultationEntry {
  const ConsultationEntry({required this.record, required this.patientName});

  final MedicalRecord record;
  final String patientName;
}
