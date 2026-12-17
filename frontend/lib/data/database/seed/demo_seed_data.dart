/// Data akun staf demo untuk seeder IstoriaMed-TL.
///
/// Sejak v0.2.0 seeder tidak lagi mengisi pasien, pemeriksaan, resep, atau
/// notifikasi fiktif. Data pasien/medis mulai kosong dan diinput melalui
/// halaman admin. Akun staf minimal (admin, dokter, perawat, bidan) tetap
/// disediakan sebagai akun demo untuk pemilihan role dan pengujian.
///
/// Seluruh nama dan nomor lisensi di sini fiktif untuk simulasi.
abstract final class DemoSeedData {
  static const String adminId = 'demo-admin-001';
  static const String doctorId = 'demo-doctor-001';
  static const String nurseId = 'demo-nurse-001';
  static const String midwifeId = 'demo-midwife-001';

  static const String adminName = 'Admin Rumah Sakit Demo';
  static const String doctorName = 'Dr. Rui Martins Demo';
  static const String nurseName = 'Nurse Isabel Guterres Demo';
  static const String midwifeName = 'Midwife Teresa Amaral Demo';

  static const String adminFacility = 'HNGV Dili';
  static const String doctorFacility = 'HNGV Dili';
  static const String nurseFacility = 'Sentru Saúde Formosa';
  static const String midwifeFacility = 'Sentru Saúde Formosa';

  /// Empat akun staf demo: satu akun untuk tiap role staf.
  static List<Map<String, Object?>> users({required String timestamp}) {
    return <Map<String, Object?>>[
      <String, Object?>{
        'id': adminId,
        'full_name': adminName,
        'birth_date': '1987-03-15',
        'birth_year': 1987,
        'gender': 'female',
        'blood_type': 'O+',
        'allergies': null,
        'municipality': 'Dili (Demo)',
        'postu': 'Vera Cruz (Demo)',
        'suco': 'Suco Ficticio 1 (Demo)',
        'aldeia': 'Aldeia Ficticia 1 (Demo)',
        'phone': null,
        'fingerprint_token': 'demo-fingerprint-admin-001',
        'role': 'admin',
        'medical_license_no': null,
        'facility_name': adminFacility,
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
        'suco': 'Suco Ficticio 2 (Demo)',
        'aldeia': 'Aldeia Ficticia 2 (Demo)',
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
        'suco': 'Suco Ficticio 3 (Demo)',
        'aldeia': 'Aldeia Ficticia 3 (Demo)',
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
        'suco': 'Suco Ficticio 4 (Demo)',
        'aldeia': 'Aldeia Ficticia 4 (Demo)',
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
}
