import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/medical_record.dart';
import 'package:istoriamed_tl/data/models/notification.dart';
import 'package:istoriamed_tl/data/models/prescription.dart';
import 'package:istoriamed_tl/data/models/user.dart';

void main() {
  group('User model', () {
    final fullRow = <String, Object?>{
      'id': 'user-1',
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
      'created_at': '2026-12-16T08:30:00.000Z',
      'updated_at': '2026-12-16T08:30:00.000Z',
    };

    test('fromMap/toMap round-trip mempertahankan field dan nullability', () {
      final user = User.fromMap(fullRow);
      expect(user.id, 'user-1');
      expect(user.birthDate, DateTime(1998, 4, 12));
      expect(user.birthYear, 1998);
      expect(user.gender, Gender.female);
      expect(user.bloodType, BloodType.oPositive);
      expect(user.phone, isNull);
      expect(user.role, UserRole.patient);
      expect(user.isDemo, isTrue);
      expect(user.createdAt.isUtc, isTrue);

      final map = user.toMap();
      expect(map['birth_date'], '1998-04-12');
      expect(map['blood_type'], 'O+');
      expect(map['phone'], isNull);
      expect(map['is_demo'], 1);
      expect(map['created_at'], '2026-12-16T08:30:00.000Z');
      expect(map['updated_at'], '2026-12-16T08:30:00.000Z');

      final roundTrip = User.fromMap(map);
      expect(roundTrip.fullName, fullRow['full_name']);
      expect(roundTrip.allergies, fullRow['allergies']);
      expect(roundTrip.fingerprintToken, fullRow['fingerprint_token']);
    });

    test('role tidak valid dan nilai enum/numerik tidak valid ditolak', () {
      expect(
        () => User.fromMap(<String, Object?>{...fullRow, 'role': 'superadmin'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        User.fromMap(<String, Object?>{...fullRow, 'role': 'admin'}).role,
        UserRole.admin,
      );
      expect(
        () => User.fromMap(<String, Object?>{...fullRow, 'gender': 'x'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => User.fromMap(<String, Object?>{...fullRow, 'blood_type': 'Z+'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => User.fromMap(<String, Object?>{...fullRow, 'birth_year': 1800}),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => User.fromMap(<String, Object?>{...fullRow, 'is_demo': 2}),
        throwsA(isA<FormatException>()),
      );
      expect(UserRole.parse('doctor'), UserRole.doctor);
      expect(UserRole.tryParse('admin'), UserRole.admin);
    });
  });

  group('Prescription model', () {
    Map<String, Object?> row({String? reminderTimes}) {
      return <String, Object?>{
        'id': 'rx-1',
        'medical_record_id': 'record-1',
        'patient_id': 'user-1',
        'medicine_name': 'Paracetamol (demo)',
        'dosage': 'Sesuai instruksi demo',
        'frequency_per_day': 3,
        'duration_days': 3,
        'reminder_times': reminderTimes,
        'start_date': '2026-12-17',
        'created_at': '2026-12-16T08:30:00.000Z',
      };
    }

    test('round-trip JSON reminder_times dan nullability', () {
      final withTimes = Prescription.fromMap(
        row(reminderTimes: '["07:00","13:00","19:00"]'),
      );
      expect(withTimes.reminderTimes, <String>['07:00', '13:00', '19:00']);
      expect(withTimes.startDate, DateTime(2026, 12, 17));
      expect(withTimes.toMap()['reminder_times'], '["07:00","13:00","19:00"]');

      final withoutTimes = Prescription.fromMap(row());
      expect(withoutTimes.reminderTimes, isNull);
      expect(withoutTimes.toMap()['reminder_times'], isNull);
    });

    test('validasi waktu, frekuensi, dan durasi', () {
      expect(
        () => Prescription.fromMap(row(reminderTimes: '["25:00"]')),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => Prescription.fromMap(row(reminderTimes: '["7:00"]')),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => Prescription.fromMap(<String, Object?>{
          ...row(),
          'frequency_per_day': 0,
        }),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => Prescription.fromMap(<String, Object?>{
          ...row(),
          'duration_days': -1,
        }),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('MedicalRecord dan Notification', () {
    test(
      'MedicalRecord mapping tanggal, nullability, dan examiner medical',
      () {
        final row = <String, Object?>{
          'id': 'record-1',
          'patient_id': 'user-1',
          'examiner_id': 'doctor-1',
          'examiner_name': 'Dr. Demo',
          'examiner_role': 'doctor',
          'facility_name': 'HNGV Dili',
          'subjective': 'Demam (demo)',
          'blood_pressure_systolic': null,
          'blood_pressure_diastolic': null,
          'temperature': 37.8,
          'weight': null,
          'pulse': 88,
          'assessment_diagnosis': null,
          'treatment_plan': null,
          'next_checkup_date': '2026-12-20',
          'created_at': '2026-12-16T08:30:00.000Z',
        };
        final record = MedicalRecord.fromMap(row);
        expect(record.examinerRole, UserRole.doctor);
        expect(record.temperature, 37.8);
        expect(record.weight, isNull);
        expect(record.nextCheckupDate, DateTime(2026, 12, 20));
        expect(record.toMap()['next_checkup_date'], '2026-12-20');
        expect(record.toMap()['blood_pressure_systolic'], isNull);

        expect(
          () => MedicalRecord.fromMap(<String, Object?>{
            ...row,
            'examiner_role': 'patient',
          }),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => MedicalRecord.fromMap(<String, Object?>{
            ...row,
            'examiner_role': 'admin',
          }),
          throwsA(isA<ArgumentError>()),
        );
      },
    );

    test('Notification mapping boolean, completed_at nullable, dan tipe', () {
      final row = <String, Object?>{
        'id': 'notif-1',
        'user_id': 'user-1',
        'prescription_id': 'rx-1',
        'medical_record_id': 'record-1',
        'type': 'medication',
        'title': 'Pengingat obat',
        'body': 'Minum obat (demo)',
        'scheduled_time': '2026-12-17T07:00:00.000Z',
        'is_completed': 0,
        'completed_at': null,
        'created_at': '2026-12-16T08:30:00.000Z',
      };
      final notification = Notification.fromMap(row);
      expect(notification.type, NotificationType.medication);
      expect(notification.isCompleted, isFalse);
      expect(notification.completedAt, isNull);
      expect(
        notification.toMap()['scheduled_time'],
        '2026-12-17T07:00:00.000Z',
      );

      final completed = Notification.fromMap(<String, Object?>{
        ...row,
        'is_completed': 1,
        'completed_at': '2026-12-17T07:10:00.000Z',
      });
      expect(completed.isCompleted, isTrue);
      expect(completed.completedAt, DateTime.utc(2026, 12, 17, 7, 10));
      expect(
        () => Notification.fromMap(<String, Object?>{...row, 'type': 'other'}),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
