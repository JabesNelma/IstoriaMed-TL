import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_settings_keys.dart';
import '../../../core/constants/reminder_constants.dart';
import '../database_schema.dart';
import 'demo_seed_data.dart';

/// Seeder data demo IstoriaMed-TL fase 1.
///
/// Aturan utama:
/// - Berjalan hanya bila marker seed belum ada (instalasi database baru).
/// - Idempotent: pemanggilan ulang tidak membuat duplikasi.
/// - Seluruh data fiktif dan ditandai DEMO.
/// - Pemanggilan dari `AppDatabase.onCreate` berada di dalam transaksi
///   pembuatan database, sehingga kegagalan seed akan me-rollback semuanya.
abstract final class DemoSeeder {
  static const String seedMarkerValue = '1';

  /// Horizon maksimum jadwal pengingat obat relatif terhadap tanggal seed.
  ///
  /// Jadwal dibatasi oleh [reminderHorizonDays] dan `duration_days` resep agar
  /// seeder tidak membuat data notifikasi tak terbatas.
  static const int reminderHorizonDays = ReminderConstants.horizonDays;

  static const int _checkupOffsetDays = 3;
  static const int _checkupHour = ReminderConstants.checkupReminderHour;
  static const int _completedReminderHour = 8;

  /// Menjalankan seed demo bila marker belum ada.
  ///
  /// Mengembalikan `true` jika seed dijalankan, `false` jika marker sudah ada.
  /// [now] dapat disuntikkan pada test agar tanggal relatif deterministik.
  static Future<bool> seedIfNeeded(DatabaseExecutor db, {DateTime? now}) async {
    final marker = await db.query(
      DatabaseSchema.appSettingsTable,
      columns: <String>['setting_value'],
      where: 'setting_key = ?',
      whereArgs: <Object?>[AppSettingsKeys.demoSeedVersion],
      limit: 1,
    );
    if (marker.isNotEmpty) {
      return false;
    }

    final seedLocal = (now ?? DateTime.now()).toLocal();
    final timestamp = seedLocal.toUtc().toIso8601String();
    final seedDate = DateTime(seedLocal.year, seedLocal.month, seedLocal.day);
    final seedDateText = _formatDate(seedDate);
    final checkupDate = seedDate.add(const Duration(days: _checkupOffsetDays));
    final checkupDateText = _formatDate(checkupDate);

    for (final user in DemoSeedData.users(timestamp: timestamp)) {
      await db.insert(
        DatabaseSchema.usersTable,
        user,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    for (final record in DemoSeedData.medicalRecords(
      nextCheckupDate: checkupDateText,
    )) {
      await db.insert(
        DatabaseSchema.medicalRecordsTable,
        record,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    for (final prescription in DemoSeedData.prescriptions(
      startDate: seedDateText,
    )) {
      await db.insert(
        DatabaseSchema.prescriptionsTable,
        prescription,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await _seedMedicationNotifications(
      db,
      seedDate: seedDate,
      createdAt: timestamp,
    );
    await _seedCheckupNotification(
      db,
      checkupDate: checkupDate,
      createdAt: timestamp,
    );
    await _seedCompletedNotification(
      db,
      seedDate: seedDate,
      createdAt: timestamp,
    );

    final settings = <String, String>{
      AppSettingsKeys.activeUserId: AppConstants.defaultActiveUserId,
      AppSettingsKeys.locale: 'tet',
      AppSettingsKeys.themeMode: 'system',
      AppSettingsKeys.demoMode: 'true',
      AppSettingsKeys.demoSeedVersion: seedMarkerValue,
    };
    for (final entry in settings.entries) {
      await db.insert(
        DatabaseSchema.appSettingsTable,
        <String, Object?>{
          'setting_key': entry.key,
          'setting_value': entry.value,
          'updated_at': timestamp,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    return true;
  }

  static Future<void> _seedMedicationNotifications(
    DatabaseExecutor db, {
    required DateTime seedDate,
    required String createdAt,
  }) async {
    final prescriptions = DemoSeedData.prescriptions(
      startDate: _formatDate(seedDate),
    );
    for (final prescription in prescriptions) {
      final prescriptionId = prescription['id'] as String;
      final patientId = prescription['patient_id'] as String;
      final recordId = prescription['medical_record_id'] as String;
      final medicineName = prescription['medicine_name'] as String;
      final durationDays = prescription['duration_days'] as int;
      final times = _parseReminderTimes(
        prescription['reminder_times'] as String,
      );
      final days = durationDays < reminderHorizonDays
          ? durationDays
          : reminderHorizonDays;

      for (var dayOffset = 0; dayOffset < days; dayOffset++) {
        final date = seedDate.add(Duration(days: dayOffset));
        for (final time in times) {
          final scheduledLocal = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
          await _insertNotificationIfAbsent(db, <String, Object?>{
            'id':
                'demo-notif-$prescriptionId-${_formatDate(date)}-'
                '${time.hour.toString().padLeft(2, '0')}'
                '${time.minute.toString().padLeft(2, '0')}',
            'user_id': patientId,
            'prescription_id': prescriptionId,
            'medical_record_id': recordId,
            'type': 'medication',
            'title': 'Pengingat obat: $medicineName',
            'body': 'Jadwal minum obat demo pukul ${_formatTime(time)}.',
            'scheduled_time': scheduledLocal.toUtc().toIso8601String(),
            'is_completed': 0,
            'completed_at': null,
            'created_at': createdAt,
          });
        }
      }
    }
  }

  static Future<void> _seedCheckupNotification(
    DatabaseExecutor db, {
    required DateTime checkupDate,
    required String createdAt,
  }) async {
    final scheduledLocal = DateTime(
      checkupDate.year,
      checkupDate.month,
      checkupDate.day,
      _checkupHour,
    );
    await _insertNotificationIfAbsent(db, <String, Object?>{
      'id': 'demo-notif-checkup-${DemoSeedData.record2Id}',
      'user_id': DemoSeedData.patient1Id,
      'prescription_id': null,
      'medical_record_id': DemoSeedData.record2Id,
      'type': 'checkup',
      'title': 'Pengingat kontrol (demo)',
      'body':
          'Jadwal kontrol ulang demo di ${DemoSeedData.nurseFacility} '
          'pada ${_formatDate(checkupDate)}.',
      'scheduled_time': scheduledLocal.toUtc().toIso8601String(),
      'is_completed': 0,
      'completed_at': null,
      'created_at': createdAt,
    });
  }

  static Future<void> _seedCompletedNotification(
    DatabaseExecutor db, {
    required DateTime seedDate,
    required String createdAt,
  }) async {
    final yesterday = seedDate.subtract(const Duration(days: 1));
    final scheduledLocal = DateTime(
      yesterday.year,
      yesterday.month,
      yesterday.day,
      _completedReminderHour,
    );
    final completedLocal = scheduledLocal.add(const Duration(minutes: 15));
    await _insertNotificationIfAbsent(db, <String, Object?>{
      'id': 'demo-notif-completed-${DemoSeedData.prescription2Id}',
      'user_id': DemoSeedData.patient1Id,
      'prescription_id': DemoSeedData.prescription2Id,
      'medical_record_id': DemoSeedData.record2Id,
      'type': 'medication',
      'title': 'Pengingat obat: Amlodipine (demo)',
      'body': 'Jadwal minum obat demo pukul 08:00.',
      'scheduled_time': scheduledLocal.toUtc().toIso8601String(),
      'is_completed': 1,
      'completed_at': completedLocal.toUtc().toIso8601String(),
      'created_at': createdAt,
    });
  }

  static Future<void> _insertNotificationIfAbsent(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final conditions = <String>[
      'user_id = ?',
      'type = ?',
      'scheduled_time = ?',
    ];
    final args = <Object?>[row['user_id'], row['type'], row['scheduled_time']];
    if (row['prescription_id'] == null) {
      conditions.add('prescription_id IS NULL');
    } else {
      conditions.add('prescription_id = ?');
      args.add(row['prescription_id']);
    }
    if (row['medical_record_id'] == null) {
      conditions.add('medical_record_id IS NULL');
    } else {
      conditions.add('medical_record_id = ?');
      args.add(row['medical_record_id']);
    }
    final existing = await db.query(
      DatabaseSchema.notificationsTable,
      columns: <String>['id'],
      where: conditions.join(' AND '),
      whereArgs: args,
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return;
    }
    await db.insert(
      DatabaseSchema.notificationsTable,
      row,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  static List<_ReminderTime> _parseReminderTimes(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      throw const FormatException('reminder_times harus berupa array JSON.');
    }
    final result = <_ReminderTime>[];
    for (final item in decoded) {
      if (item is! String) {
        throw const FormatException('Setiap reminder time harus string.');
      }
      final parts = item.split(':');
      if (parts.length != 2) {
        throw FormatException('Format waktu tidak valid: $item');
      }
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
        throw FormatException('Format waktu tidak valid: $item');
      }
      result.add(_ReminderTime(hour, minute));
    }
    return result;
  }

  static String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static String _formatTime(_ReminderTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _ReminderTime {
  const _ReminderTime(this.hour, this.minute);

  final int hour;
  final int minute;
}
