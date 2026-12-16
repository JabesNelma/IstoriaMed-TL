import 'dart:convert';

import '../../core/utils/date_codec.dart';
import 'mapping_helpers.dart';

/// Model typed untuk baris tabel `prescriptions`.
class Prescription {
  Prescription({
    required this.id,
    required this.medicalRecordId,
    required this.patientId,
    required this.medicineName,
    required this.dosage,
    required this.frequencyPerDay,
    required this.durationDays,
    this.reminderTimes,
    required this.startDate,
    required this.createdAt,
  }) {
    if (frequencyPerDay <= 0) {
      throw ArgumentError.value(
        frequencyPerDay,
        'frequencyPerDay',
        'Harus lebih dari 0',
      );
    }
    if (durationDays <= 0) {
      throw ArgumentError.value(
        durationDays,
        'durationDays',
        'Harus lebih dari 0',
      );
    }
    final times = reminderTimes;
    if (times != null) {
      for (final time in times) {
        if (!_timePattern.hasMatch(time) || !_isValidTime(time)) {
          throw ArgumentError.value(
            time,
            'reminderTimes',
            'Waktu pengingat harus berformat HH:mm yang valid',
          );
        }
      }
    }
  }

  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  static bool _isValidTime(String value) => _timePattern.hasMatch(value);

  final String id;
  final String medicalRecordId;
  final String patientId;
  final String medicineName;
  final String dosage;
  final int frequencyPerDay;
  final int durationDays;

  /// Daftar waktu lokal `HH:mm` hasil decode JSON `reminder_times`.
  ///
  /// Bernilai `null` bila kolom database `NULL`; daftar kosong tetap
  /// dibedakan dari `null` saat round-trip.
  final List<String>? reminderTimes;
  final DateTime startDate;
  final DateTime createdAt;

  factory Prescription.fromMap(Map<String, Object?> row) {
    final rawReminderTimes = optionalString(row, 'reminder_times');
    List<String>? reminderTimes;
    if (rawReminderTimes != null) {
      final decoded = jsonDecode(rawReminderTimes);
      if (decoded is! List<Object?>) {
        throw const FormatException('reminder_times harus berupa array JSON');
      }
      reminderTimes = <String>[];
      for (final item in decoded) {
        if (item is! String) {
          throw const FormatException('Elemen reminder_times harus string');
        }
        reminderTimes.add(item);
      }
    }
    return Prescription(
      id: requireString(row, 'id'),
      medicalRecordId: requireString(row, 'medical_record_id'),
      patientId: requireString(row, 'patient_id'),
      medicineName: requireString(row, 'medicine_name'),
      dosage: requireString(row, 'dosage'),
      frequencyPerDay: requireInt(row, 'frequency_per_day'),
      durationDays: requireInt(row, 'duration_days'),
      reminderTimes: reminderTimes,
      startDate: DateCodec.parseDateOnly(requireString(row, 'start_date'))!,
      createdAt: DateCodec.parseTimestamp(requireString(row, 'created_at'))!,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'medical_record_id': medicalRecordId,
      'patient_id': patientId,
      'medicine_name': medicineName,
      'dosage': dosage,
      'frequency_per_day': frequencyPerDay,
      'duration_days': durationDays,
      'reminder_times': reminderTimes == null
          ? null
          : jsonEncode(reminderTimes),
      'start_date': DateCodec.formatDateOnly(startDate),
      'created_at': DateCodec.formatTimestamp(createdAt),
    };
  }
}
