import 'package:sqflite/sqflite.dart';

import '../../core/constants/reminder_constants.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../models/medical_record.dart';
import '../models/prescription.dart';
import 'base_repository.dart';

/// Membentuk jadwal reminder lokal di tabel `notifications` dari data resep
/// dan jadwal kontrol pasien.
///
/// Operasi bersifat idempotent: kombinasi notifikasi yang sudah ada tidak
/// dibuat ulang, sehingga membuka ulang layar Notifikasi tidak menghasilkan
/// duplikat. Pembentukan jadwal dibatasi [ReminderConstants.horizonDays] hari
/// ke depan dan tidak pernah mengubah status `is_completed` reminder lama.
class ReminderScheduler extends BaseRepository {
  ReminderScheduler(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Membuat reminder yang belum ada untuk [patientId].
  ///
  /// Mengembalikan jumlah notifikasi baru yang diinsert. Seluruh operasi
  /// berjalan dalam satu transaksi.
  Future<int> ensureScheduledForPatient(
    String patientId, {
    DateTime? now,
  }) async {
    final reference = (now ?? _clock()).toLocal();
    final today = DateTime(reference.year, reference.month, reference.day);
    final createdAt = reference.toUtc().toIso8601String();

    return transaction((txn) async {
      var inserted = 0;
      inserted += await _ensureMedicationReminders(
        txn,
        patientId: patientId,
        today: today,
        createdAt: createdAt,
      );
      inserted += await _ensureCheckupReminders(
        txn,
        patientId: patientId,
        createdAt: createdAt,
      );
      return inserted;
    });
  }

  Future<int> _ensureMedicationReminders(
    Transaction txn, {
    required String patientId,
    required DateTime today,
    required String createdAt,
  }) async {
    final rows = await txn.query(
      DatabaseSchema.prescriptionsTable,
      where: 'patient_id = ?',
      whereArgs: <Object?>[patientId],
      orderBy: 'start_date ASC, id ASC',
    );

    final horizonEndExclusive = DateTime(
      today.year,
      today.month,
      today.day + ReminderConstants.horizonDays,
    );
    var inserted = 0;

    for (final row in rows) {
      final prescription = Prescription.fromMap(row);
      final times = prescription.reminderTimes;
      if (times == null || times.isEmpty) {
        continue;
      }

      final start = DateTime(
        prescription.startDate.year,
        prescription.startDate.month,
        prescription.startDate.day,
      );
      final prescriptionEndExclusive = DateTime(
        start.year,
        start.month,
        start.day + prescription.durationDays,
      );
      final rangeStart = today.isAfter(start) ? today : start;
      final rangeEnd = horizonEndExclusive.isBefore(prescriptionEndExclusive)
          ? horizonEndExclusive
          : prescriptionEndExclusive;
      if (!rangeStart.isBefore(rangeEnd)) {
        continue;
      }

      for (
        var day = rangeStart;
        day.isBefore(rangeEnd);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        for (final time in times) {
          final parts = time.split(':');
          final hour = int.parse(parts[0]);
          final minute = int.parse(parts[1]);
          final scheduledLocal = DateTime(
            day.year,
            day.month,
            day.day,
            hour,
            minute,
          );
          final scheduledUtc = scheduledLocal.toUtc().toIso8601String();

          final alreadyExists = await _exists(
            txn,
            userId: patientId,
            type: NotificationType.medication,
            scheduledTime: scheduledUtc,
            prescriptionId: prescription.id,
          );
          if (alreadyExists) {
            continue;
          }

          final dateToken = _formatDateToken(day);
          final timeToken = _formatTimeToken(hour, minute);
          final timeText =
              '${hour.toString().padLeft(2, '0')}:'
              '${minute.toString().padLeft(2, '0')}';
          await txn.insert(
            DatabaseSchema.notificationsTable,
            <String, Object?>{
              'id': 'notif-med-${prescription.id}-$dateToken-$timeToken',
              'user_id': patientId,
              'prescription_id': prescription.id,
              'medical_record_id': prescription.medicalRecordId,
              'type': NotificationType.medication.dbValue,
              'title': 'Pengingat obat: ${prescription.medicineName}',
              'body':
                  'Jadwal minum obat pukul $timeText. '
                  'Dosis: ${prescription.dosage}.',
              'scheduled_time': scheduledUtc,
              'is_completed': 0,
              'completed_at': null,
              'created_at': createdAt,
            },
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          inserted++;
        }
      }
    }

    return inserted;
  }

  Future<int> _ensureCheckupReminders(
    Transaction txn, {
    required String patientId,
    required String createdAt,
  }) async {
    final rows = await txn.query(
      DatabaseSchema.medicalRecordsTable,
      where: 'patient_id = ? AND next_checkup_date IS NOT NULL',
      whereArgs: <Object?>[patientId],
      orderBy: 'created_at DESC, id ASC',
    );

    var inserted = 0;
    for (final row in rows) {
      final record = MedicalRecord.fromMap(row);
      final checkupDate = record.nextCheckupDate;
      if (checkupDate == null) {
        continue;
      }

      final alreadyExists = await _exists(
        txn,
        userId: patientId,
        type: NotificationType.checkup,
        medicalRecordId: record.id,
      );
      if (alreadyExists) {
        continue;
      }

      final scheduledLocal = DateTime(
        checkupDate.year,
        checkupDate.month,
        checkupDate.day,
        ReminderConstants.checkupReminderHour,
      );
      final dateText =
          '${checkupDate.day.toString().padLeft(2, '0')}/'
          '${checkupDate.month.toString().padLeft(2, '0')}/'
          '${checkupDate.year.toString().padLeft(4, '0')}';

      await txn.insert(
        DatabaseSchema.notificationsTable,
        <String, Object?>{
          'id': 'notif-checkup-${record.id}',
          'user_id': patientId,
          'prescription_id': null,
          'medical_record_id': record.id,
          'type': NotificationType.checkup.dbValue,
          'title': 'Pengingat kontrol',
          'body':
              'Jadwal kontrol ulang di ${record.facilityName} pada '
              '$dateText.',
          'scheduled_time': scheduledLocal.toUtc().toIso8601String(),
          'is_completed': 0,
          'completed_at': null,
          'created_at': createdAt,
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      inserted++;
    }

    return inserted;
  }

  Future<bool> _exists(
    Transaction txn, {
    required String userId,
    required NotificationType type,
    String? scheduledTime,
    String? prescriptionId,
    String? medicalRecordId,
  }) async {
    final conditions = <String>['user_id = ?', 'type = ?'];
    final args = <Object?>[userId, type.dbValue];
    if (scheduledTime != null) {
      conditions.add('scheduled_time = ?');
      args.add(scheduledTime);
    }
    if (prescriptionId != null) {
      conditions.add('prescription_id = ?');
      args.add(prescriptionId);
    }
    if (medicalRecordId != null) {
      conditions.add('medical_record_id = ?');
      args.add(medicalRecordId);
    }
    final rows = await txn.query(
      DatabaseSchema.notificationsTable,
      columns: <String>['id'],
      where: conditions.join(' AND '),
      whereArgs: args,
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  static String _formatDateToken(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year$month$day';
  }

  static String _formatTimeToken(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}'
        '${minute.toString().padLeft(2, '0')}';
  }
}
