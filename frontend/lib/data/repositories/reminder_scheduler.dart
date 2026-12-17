import 'package:sqflite/sqflite.dart';

import '../../core/constants/reminder_constants.dart';
import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../models/medical_record.dart';
import '../models/notification.dart';
import '../models/prescription.dart';
import '../sync/sync_outbox.dart';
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
    final createdAtUtc = reference.toUtc();

    final inserted = await transaction((txn) async {
      var count = 0;
      count += await _ensureMedicationReminders(
        txn,
        patientId: patientId,
        today: today,
        createdAtUtc: createdAtUtc,
      );
      count += await _ensureCheckupReminders(
        txn,
        patientId: patientId,
        createdAtUtc: createdAtUtc,
      );
      return count;
    });
    if (inserted > 0) {
      database.notifyLocalWrite();
    }
    return inserted;
  }

  Future<int> _ensureMedicationReminders(
    Transaction txn, {
    required String patientId,
    required DateTime today,
    required DateTime createdAtUtc,
  }) async {
    final rows = await txn.query(
      DatabaseSchema.prescriptionsTable,
      where: 'patient_id = ?',
      whereArgs: <Object?>[patientId],
      orderBy: 'start_date ASC, id ASC',
    );

    var inserted = 0;
    for (final row in rows) {
      final prescription = Prescription.fromMap(row);
      final reminders = buildMedicationReminders(
        prescription,
        today: today,
        createdAtUtc: createdAtUtc,
      );
      for (final reminder in reminders) {
        final alreadyExists = await _exists(
          txn,
          userId: patientId,
          type: NotificationType.medication,
          scheduledTime: DateCodec.formatTimestamp(reminder.scheduledTime),
          prescriptionId: prescription.id,
        );
        if (alreadyExists) {
          continue;
        }
        await txn.insert(
          DatabaseSchema.notificationsTable,
          reminder.toMap()
            ..['client_id'] = reminder.id
            ..['sync_status'] = SyncStatus.pending.dbValue
            ..['updated_at'] = DateCodec.formatTimestamp(createdAtUtc),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
        await enqueueOutbox(
          txn,
          resource: SyncResources.notifications,
          clientId: reminder.id,
          updatedAt: createdAtUtc,
        );
        inserted++;
      }
    }

    return inserted;
  }

  Future<int> _ensureCheckupReminders(
    Transaction txn, {
    required String patientId,
    required DateTime createdAtUtc,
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
      final reminder = buildCheckupReminder(record, createdAtUtc: createdAtUtc);
      if (reminder == null) {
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

      await txn.insert(
        DatabaseSchema.notificationsTable,
        reminder.toMap()
          ..['client_id'] = reminder.id
          ..['sync_status'] = SyncStatus.pending.dbValue
          ..['updated_at'] = DateCodec.formatTimestamp(createdAtUtc),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.notifications,
        clientId: reminder.id,
        updatedAt: createdAtUtc,
      );
      inserted++;
    }

    return inserted;
  }

  /// Membentuk seluruh reminder obat untuk [prescription] dalam horizon
  /// [ReminderConstants.horizonDays] hari mulai [today].
  ///
  /// Tidak menyentuh database sehingga dapat dipakai baik oleh
  /// [ensureScheduledForPatient] maupun oleh transaksi simpan pemeriksaan.
  /// Mengembalikan daftar kosong bila `reminder_times` kosong/`null`.
  static List<Notification> buildMedicationReminders(
    Prescription prescription, {
    required DateTime today,
    required DateTime createdAtUtc,
  }) {
    final times = prescription.reminderTimes;
    if (times == null || times.isEmpty) {
      return const <Notification>[];
    }

    final horizonEndExclusive = DateTime(
      today.year,
      today.month,
      today.day + ReminderConstants.horizonDays,
    );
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
      return const <Notification>[];
    }

    final reminders = <Notification>[];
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
        final dateToken = formatDateToken(day);
        final timeToken = formatTimeToken(hour, minute);
        final timeText =
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
        reminders.add(
          Notification(
            id: 'notif-med-${prescription.id}-$dateToken-$timeToken',
            userId: prescription.patientId,
            prescriptionId: prescription.id,
            medicalRecordId: prescription.medicalRecordId,
            type: NotificationType.medication,
            title: 'Pengingat obat: ${prescription.medicineName}',
            body:
                'Jadwal minum obat pukul $timeText. '
                'Dosis: ${prescription.dosage}.',
            scheduledTime: scheduledLocal.toUtc(),
            isCompleted: false,
            createdAt: createdAtUtc,
          ),
        );
      }
    }
    return reminders;
  }

  /// Membentuk reminder kontrol untuk [record] bila `next_checkup_date` ada.
  static Notification? buildCheckupReminder(
    MedicalRecord record, {
    required DateTime createdAtUtc,
  }) {
    final checkupDate = record.nextCheckupDate;
    if (checkupDate == null) {
      return null;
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

    return Notification(
      id: 'notif-checkup-${record.id}',
      userId: record.patientId,
      medicalRecordId: record.id,
      type: NotificationType.checkup,
      title: 'Pengingat kontrol',
      body: 'Jadwal kontrol ulang di ${record.facilityName} pada $dateText.',
      scheduledTime: scheduledLocal.toUtc(),
      isCompleted: false,
      createdAt: createdAtUtc,
    );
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

  static String formatDateToken(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year$month$day';
  }

  static String formatTimeToken(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}'
        '${minute.toString().padLeft(2, '0')}';
  }
}
