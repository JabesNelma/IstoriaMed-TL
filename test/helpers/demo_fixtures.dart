import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Fixture pasien/medis fiktif untuk test yang membutuhkan data contoh.
///
/// Sejak v0.2.0 seeder produksi hanya mengisi akun staf (admin, dokter,
/// perawat, bidan). Test yang membutuhkan pasien/pemeriksaan dapat memanggil
/// [seedLegacyDemoData] setelah database dibuka; data ini tidak pernah
/// di-seed oleh aplikasi.
abstract final class DemoFixtures {
  static const String adminId = 'demo-admin-001';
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

  static const String record1CreatedAt = '2026-12-10T02:00:00.000Z';
  static const String record2CreatedAt = '2026-12-14T01:30:00.000Z';
  static const String record3CreatedAt = '2026-12-12T03:00:00.000Z';

  static const String adminName = 'Admin Rumah Sakit Demo';
  static const String doctorName = 'Dr. Rui Martins Demo';
  static const String nurseName = 'Nurse Isabel Guterres Demo';
  static const String midwifeName = 'Midwife Teresa Amaral Demo';

  static const String adminFacility = 'HNGV Dili';
  static const String doctorFacility = 'HNGV Dili';
  static const String nurseFacility = 'Sentru Saúde Formosa';
  static const String midwifeFacility = 'Sentru Saúde Formosa';

  static const String prescription1ReminderTimes = '["07:00","13:00","19:00"]';
  static const String prescription2ReminderTimes = '["08:00"]';

  static List<Map<String, Object?>> _patients({required String timestamp}) {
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
    ];
  }

  static Future<void> seedLegacyDemoData(
    DatabaseExecutor db, {
    DateTime? now,
  }) async {
    final seedLocal = (now ?? DateTime(2026, 12, 17, 8, 0)).toLocal();
    final timestamp = seedLocal.toUtc().toIso8601String();
    final seedDate = DateTime(seedLocal.year, seedLocal.month, seedLocal.day);
    final seedDateText = _formatDate(seedDate);
    final checkupDate = seedDate.add(const Duration(days: 3));
    final checkupDateText = _formatDate(checkupDate);

    for (final row in _patients(timestamp: timestamp)) {
      await db.insert(
        'users',
        row,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final records = <Map<String, Object?>>[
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
        'next_checkup_date': checkupDateText,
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
    for (final row in records) {
      await db.insert(
        'medical_records',
        row,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final prescriptions = <Map<String, Object?>>[
      <String, Object?>{
        'id': prescription1Id,
        'medical_record_id': record1Id,
        'patient_id': patient1Id,
        'medicine_name': 'Paracetamol (demo)',
        'dosage': 'Sesuai instruksi demo',
        'frequency_per_day': 3,
        'duration_days': 3,
        'reminder_times': prescription1ReminderTimes,
        'start_date': seedDateText,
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
        'start_date': seedDateText,
        'created_at': record2CreatedAt,
      },
    ];
    for (final row in prescriptions) {
      await db.insert(
        'prescriptions',
        row,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await _seedNotifications(
      db,
      seedDate: seedDate,
      checkupDate: checkupDate,
      createdAt: timestamp,
    );

    // Test legacy mengharapkan akun aktif pasien contoh (perilaku seeder
    // sebelum v0.2.0). Seeder produksi kini default ke admin.
    await db.insert('app_settings', <String, Object?>{
      'setting_key': 'active_user_id',
      'setting_value': patient1Id,
      'updated_at': timestamp,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> _seedNotifications(
    DatabaseExecutor db, {
    required DateTime seedDate,
    required DateTime checkupDate,
    required String createdAt,
  }) async {
    final prescriptions = <Map<String, Object?>>[
      <String, Object?>{
        'id': prescription1Id,
        'patient_id': patient1Id,
        'medical_record_id': record1Id,
        'medicine_name': 'Paracetamol (demo)',
        'duration_days': 3,
        'reminder_times': prescription1ReminderTimes,
      },
      <String, Object?>{
        'id': prescription2Id,
        'patient_id': patient1Id,
        'medical_record_id': record2Id,
        'medicine_name': 'Amlodipine (demo)',
        'duration_days': 7,
        'reminder_times': prescription2ReminderTimes,
      },
    ];
    for (final prescription in prescriptions) {
      final prescriptionId = prescription['id'] as String;
      final patientId = prescription['patient_id'] as String;
      final recordId = prescription['medical_record_id'] as String;
      final medicineName = prescription['medicine_name'] as String;
      final durationDays = prescription['duration_days'] as int;
      final times =
          jsonDecode(prescription['reminder_times'] as String) as List<dynamic>;
      for (var dayOffset = 0; dayOffset < durationDays; dayOffset++) {
        final date = seedDate.add(Duration(days: dayOffset));
        for (final raw in times) {
          final parts = (raw as String).split(':');
          final hour = int.parse(parts[0]);
          final minute = int.parse(parts[1]);
          final scheduledLocal = DateTime(
            date.year,
            date.month,
            date.day,
            hour,
            minute,
          );
          await _insertNotification(db, <String, Object?>{
            'id':
                'demo-notif-$prescriptionId-${_formatDate(date)}-'
                '${hour.toString().padLeft(2, '0')}'
                '${minute.toString().padLeft(2, '0')}',
            'user_id': patientId,
            'prescription_id': prescriptionId,
            'medical_record_id': recordId,
            'type': 'medication',
            'title': 'Pengingat obat: $medicineName',
            'body':
                'Jadwal minum obat demo pukul '
                '${hour.toString().padLeft(2, '0')}:'
                '${minute.toString().padLeft(2, '0')}.',
            'scheduled_time': scheduledLocal.toUtc().toIso8601String(),
            'is_completed': 0,
            'completed_at': null,
            'created_at': createdAt,
          });
        }
      }
    }

    final checkupLocal = DateTime(
      checkupDate.year,
      checkupDate.month,
      checkupDate.day,
      9,
    );
    await _insertNotification(db, <String, Object?>{
      'id': 'demo-notif-checkup-$record2Id',
      'user_id': patient1Id,
      'prescription_id': null,
      'medical_record_id': record2Id,
      'type': 'checkup',
      'title': 'Pengingat kontrol (demo)',
      'body':
          'Jadwal kontrol ulang demo di $nurseFacility '
          'pada ${_formatDate(checkupDate)}.',
      'scheduled_time': checkupLocal.toUtc().toIso8601String(),
      'is_completed': 0,
      'completed_at': null,
      'created_at': createdAt,
    });

    final yesterday = seedDate.subtract(const Duration(days: 1));
    final scheduledLocal = DateTime(
      yesterday.year,
      yesterday.month,
      yesterday.day,
      8,
    );
    final completedLocal = scheduledLocal.add(const Duration(minutes: 15));
    await _insertNotification(db, <String, Object?>{
      'id': 'demo-notif-completed-$prescription2Id',
      'user_id': patient1Id,
      'prescription_id': prescription2Id,
      'medical_record_id': record2Id,
      'type': 'medication',
      'title': 'Pengingat obat: Amlodipine (demo)',
      'body': 'Jadwal minum obat demo pukul 08:00.',
      'scheduled_time': scheduledLocal.toUtc().toIso8601String(),
      'is_completed': 1,
      'completed_at': completedLocal.toUtc().toIso8601String(),
      'created_at': createdAt,
    });
  }

  static Future<void> _insertNotification(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    await db.insert(
      'notifications',
      row,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  static String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
