/// Data dummy statis untuk demo seeder IstoriaMed-TL.
///
/// Seluruh nama, alamat, nomor lisensi, dan data klinis di sini adalah fiktif
/// untuk simulasi fase 1 dan tidak boleh dipakai untuk keputusan klinis.
abstract final class DemoSeedData {
  static const String patient1Id = 'demo-patient-001';
  static const String patient2Id = 'demo-patient-002';
  static const String patient3Id = 'demo-patient-003';
  static const String doctorId = 'demo-doctor-001';
  static const String nurseId = 'demo-nurse-001';
  static const String midwifeId = 'demo-midwife-001';

  static const String record1Id = 'demo-record-001';
  static const String record2Id = 'demo-record-002';
  static const String record3Id = 'demo-record-003';

  static const String prescription1Id = 'demo-rx-001';
  static const String prescription2Id = 'demo-rx-002';

  /// Timestamp pemeriksaan lama dipertahankan statis sesuai `docs/SCHEMA.md`
  /// agar tidak diubah menjadi waktu sekarang saat seed dijalankan.
  static const String record1CreatedAt = '2026-12-10T02:00:00.000Z';
  static const String record2CreatedAt = '2026-12-14T01:30:00.000Z';
  static const String record3CreatedAt = '2026-12-12T03:00:00.000Z';

  static const String doctorName = 'Dr. Rui Martins Demo';
  static const String nurseName = 'Nurse Isabel Guterres Demo';
  static const String midwifeName = 'Midwife Teresa Amaral Demo';

  static const String doctorFacility = 'HNGV Dili';
  static const String nurseFacility = 'Sentru Saúde Formosa';
  static const String midwifeFacility = 'Sentru Saúde Formosa';

  static const String prescription1ReminderTimes = '["07:00","13:00","19:00"]';
  static const String prescription2ReminderTimes = '["08:00"]';

  /// Enam akun dummy: tiga pasien dan satu akun untuk tiap role tenaga medis.
  static List<Map<String, Object?>> users({required String timestamp}) {
    return <Map<String, Object?>>[
      <String, Object?>{
        'id': patient1Id,
        'full_name': 'Maria da Costa Demo',
        'birth_date': '1998-04-12',
        'birth_year': 1998,
        'gender': 'female',
        'blood_type': 'O+',
        'allergies': 'Penicillin (demo)',
        'municipality': 'Dili (Demo)',
        'postu': 'Dom Aleixo (Demo)',
        'suco': 'Bairro Pite (Demo)',
        'aldeia': 'Aldeia Ficticia 1 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-patient-001',
        'role': 'patient',
        'medical_license_no': null,
        'facility_name': null,
        'is_demo': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      },
      <String, Object?>{
        'id': patient2Id,
        'full_name': 'Domingos Freitas Demo',
        'birth_date': '1954-09-03',
        'birth_year': 1954,
        'gender': 'male',
        'blood_type': 'A+',
        'allergies': null,
        'municipality': 'Baucau (Demo)',
        'postu': 'Baucau (Demo)',
        'suco': 'Suco Ficticio 2 (Demo)',
        'aldeia': 'Aldeia Ficticia 2 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-patient-002',
        'role': 'patient',
        'medical_license_no': null,
        'facility_name': null,
        'is_demo': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      },
      <String, Object?>{
        'id': patient3Id,
        'full_name': 'Ana Soares Demo',
        'birth_date': '2005-02-20',
        'birth_year': 2005,
        'gender': 'female',
        'blood_type': null,
        'allergies': 'Tidak ada alergi yang diketahui (demo)',
        'municipality': 'Ermera (Demo)',
        'postu': 'Gleno (Demo)',
        'suco': 'Suco Ficticio 3 (Demo)',
        'aldeia': 'Aldeia Ficticia 3 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-patient-003',
        'role': 'patient',
        'medical_license_no': null,
        'facility_name': null,
        'is_demo': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      },
      <String, Object?>{
        'id': doctorId,
        'full_name': doctorName,
        'birth_date': '1985-06-10',
        'birth_year': 1985,
        'gender': 'male',
        'blood_type': 'A+',
        'allergies': null,
        'municipality': 'Dili (Demo)',
        'postu': 'Vera Cruz (Demo)',
        'suco': 'Suco Ficticio 4 (Demo)',
        'aldeia': 'Aldeia Ficticia 4 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-doctor-001',
        'role': 'doctor',
        'medical_license_no': 'DEMO-LICENSE-DOCTOR-001',
        'facility_name': doctorFacility,
        'is_demo': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      },
      <String, Object?>{
        'id': nurseId,
        'full_name': nurseName,
        'birth_date': '1990-01-18',
        'birth_year': 1990,
        'gender': 'female',
        'blood_type': 'O+',
        'allergies': null,
        'municipality': 'Dili (Demo)',
        'postu': 'Dom Aleixo (Demo)',
        'suco': 'Suco Ficticio 5 (Demo)',
        'aldeia': 'Aldeia Ficticia 5 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-nurse-001',
        'role': 'nurse',
        'medical_license_no': 'DEMO-LICENSE-NURSE-001',
        'facility_name': nurseFacility,
        'is_demo': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      },
      <String, Object?>{
        'id': midwifeId,
        'full_name': midwifeName,
        'birth_date': '1988-11-22',
        'birth_year': 1988,
        'gender': 'female',
        'blood_type': 'B+',
        'allergies': null,
        'municipality': 'Dili (Demo)',
        'postu': 'Dom Aleixo (Demo)',
        'suco': 'Suco Ficticio 6 (Demo)',
        'aldeia': 'Aldeia Ficticia 6 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-midwife-001',
        'role': 'midwife',
        'medical_license_no': 'DEMO-LICENSE-MIDWIFE-001',
        'facility_name': midwifeFacility,
        'is_demo': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      },
    ];
  }

  /// Tiga pemeriksaan fiktif dengan metadata audit snapshot pemeriksa.
  static List<Map<String, Object?>> medicalRecords({
    required String nextCheckupDate,
  }) {
    return <Map<String, Object?>>[
      <String, Object?>{
        'id': record1Id,
        'patient_id': patient1Id,
        'examiner_id': doctorId,
        'examiner_name': doctorName,
        'examiner_role': 'doctor',
        'facility_name': doctorFacility,
        'subjective': 'Demam dan batuk sejak dua hari (demo)',
        'blood_pressure_systolic': 120,
        'blood_pressure_diastolic': 80,
        'temperature': 37.8,
        'weight': 58.0,
        'pulse': 88,
        'assessment_diagnosis': 'ISPA (demo)',
        'treatment_plan': 'Istirahat, hidrasi, dan pemantauan (demo)',
        'next_checkup_date': null,
        'created_at': record1CreatedAt,
      },
      <String, Object?>{
        'id': record2Id,
        'patient_id': patient1Id,
        'examiner_id': nurseId,
        'examiner_name': nurseName,
        'examiner_role': 'nurse',
        'facility_name': nurseFacility,
        'subjective': 'Kontrol dan pemantauan tekanan darah (demo)',
        'blood_pressure_systolic': 130,
        'blood_pressure_diastolic': 85,
        'temperature': 36.7,
        'weight': 59.0,
        'pulse': 76,
        'assessment_diagnosis': 'Hipertensi (riwayat demo)',
        'treatment_plan': 'Lanjutkan pemantauan (demo)',
        'next_checkup_date': nextCheckupDate,
        'created_at': record2CreatedAt,
      },
      <String, Object?>{
        'id': record3Id,
        'patient_id': patient2Id,
        'examiner_id': doctorId,
        'examiner_name': doctorName,
        'examiner_role': 'doctor',
        'facility_name': doctorFacility,
        'subjective': 'Demam dan lemas (demo)',
        'blood_pressure_systolic': 110,
        'blood_pressure_diastolic': 70,
        'temperature': 38.5,
        'weight': 62.0,
        'pulse': 92,
        'assessment_diagnosis': 'Malaria (demo)',
        'treatment_plan': 'Rujukan dan pemantauan lanjutan (demo)',
        'next_checkup_date': null,
        'created_at': record3CreatedAt,
      },
    ];
  }

  /// Dua item resep demo dengan jadwal pengingat eksplisit.
  static List<Map<String, Object?>> prescriptions({required String startDate}) {
    return <Map<String, Object?>>[
      <String, Object?>{
        'id': prescription1Id,
        'medical_record_id': record1Id,
        'patient_id': patient1Id,
        'medicine_name': 'Paracetamol (demo)',
        'dosage': 'Sesuai instruksi demo',
        'frequency_per_day': 3,
        'duration_days': 3,
        'reminder_times': prescription1ReminderTimes,
        'start_date': startDate,
        'created_at': record1CreatedAt,
      },
      <String, Object?>{
        'id': prescription2Id,
        'medical_record_id': record2Id,
        'patient_id': patient1Id,
        'medicine_name': 'Amlodipine (demo)',
        'dosage': 'Sesuai instruksi demo',
        'frequency_per_day': 1,
        'duration_days': 7,
        'reminder_times': prescription2ReminderTimes,
        'start_date': startDate,
        'created_at': record2CreatedAt,
      },
    ];
  }
}
