import '../../core/utils/date_codec.dart';
import 'enums.dart';
import 'mapping_helpers.dart';

/// Model typed untuk baris tabel `notifications`.
class Notification {
  Notification({
    required this.id,
    required this.userId,
    this.prescriptionId,
    this.medicalRecordId,
    required this.type,
    required this.title,
    required this.body,
    required this.scheduledTime,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String userId;
  final String? prescriptionId;
  final String? medicalRecordId;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime scheduledTime;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final SyncStatus syncStatus;

  factory Notification.fromMap(Map<String, Object?> row) {
    return Notification(
      id: requireString(row, 'id'),
      userId: requireString(row, 'user_id'),
      prescriptionId: optionalString(row, 'prescription_id'),
      medicalRecordId: optionalString(row, 'medical_record_id'),
      type: NotificationType.parse(requireString(row, 'type')),
      title: requireString(row, 'title'),
      body: requireString(row, 'body'),
      scheduledTime: DateCodec.parseTimestamp(
        requireString(row, 'scheduled_time'),
      )!,
      isCompleted: requireBoolFromInt(row, 'is_completed'),
      completedAt: DateCodec.parseTimestamp(
        optionalString(row, 'completed_at'),
      ),
      createdAt: DateCodec.parseTimestamp(requireString(row, 'created_at'))!,
      syncStatus: SyncStatus.parse(optionalString(row, 'sync_status')),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'user_id': userId,
      'prescription_id': prescriptionId,
      'medical_record_id': medicalRecordId,
      'type': type.dbValue,
      'title': title,
      'body': body,
      'scheduled_time': DateCodec.formatTimestamp(scheduledTime),
      'is_completed': isCompleted ? 1 : 0,
      'completed_at': DateCodec.formatTimestamp(completedAt),
      'created_at': DateCodec.formatTimestamp(createdAt),
    };
  }
}
