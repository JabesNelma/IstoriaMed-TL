import '../../core/utils/date_codec.dart';
import 'enums.dart';
import 'mapping_helpers.dart';

/// Model typed untuk baris tabel `doctor_schedules`.
class DoctorSchedule {
  DoctorSchedule({
    required this.id,
    required this.doctorId,
    required this.scheduleDate,
    required this.startTime,
    required this.endTime,
    required this.isPresent,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  }) {
    if (!isValidTime(startTime) || !isValidTime(endTime)) {
      throw ArgumentError('Jam jadwal harus berformat HH:mm');
    }
    if (timeToMinutes(startTime) >= timeToMinutes(endTime)) {
      throw ArgumentError('Jam mulai harus lebih awal dari jam selesai');
    }
  }

  final String id;
  final String doctorId;

  /// Tanggal lokal tanpa komponen jam.
  final DateTime scheduleDate;

  /// Format `HH:mm` 24 jam.
  final String startTime;

  /// Format `HH:mm` 24 jam.
  final String endTime;

  final bool isPresent;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  /// Apakah jadwal aktif pada [time] (`HH:mm`), memakai rentang
  /// `[startTime, endTime)`.
  bool isActiveAt(String time) {
    if (!isValidTime(time)) {
      return false;
    }
    final minutes = timeToMinutes(time);
    return minutes >= timeToMinutes(startTime) &&
        minutes < timeToMinutes(endTime);
  }

  DoctorSchedule copyWith({
    String? doctorId,
    DateTime? scheduleDate,
    String? startTime,
    String? endTime,
    bool? isPresent,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return DoctorSchedule(
      id: id,
      doctorId: doctorId ?? this.doctorId,
      scheduleDate: scheduleDate ?? this.scheduleDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isPresent: isPresent ?? this.isPresent,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  factory DoctorSchedule.fromMap(Map<String, Object?> row) {
    return DoctorSchedule(
      id: requireString(row, 'id'),
      doctorId: requireString(row, 'doctor_id'),
      scheduleDate: DateCodec.parseDateOnly(
        requireString(row, 'schedule_date'),
      )!,
      startTime: requireString(row, 'start_time'),
      endTime: requireString(row, 'end_time'),
      isPresent: requireBoolFromInt(row, 'is_present'),
      updatedAt: DateCodec.parseTimestamp(requireString(row, 'updated_at'))!,
      syncStatus: SyncStatus.parse(optionalString(row, 'sync_status')),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'doctor_id': doctorId,
      'schedule_date': DateCodec.formatDateOnly(scheduleDate),
      'start_time': startTime,
      'end_time': endTime,
      'is_present': isPresent ? 1 : 0,
      'updated_at': DateCodec.formatTimestamp(updatedAt),
    };
  }

  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  static bool isValidTime(String value) => _timePattern.hasMatch(value);

  static int timeToMinutes(String value) {
    if (!isValidTime(value)) {
      throw FormatException('Jam harus berformat HH:mm: $value');
    }
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static String formatTimeOfDay(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
}
