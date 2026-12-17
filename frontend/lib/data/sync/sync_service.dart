import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_settings_keys.dart';
import '../../core/utils/date_codec.dart';
import '../api/api_client.dart';
import '../auth/server_roles.dart';
import '../database/app_database.dart';
import '../database/database_schema.dart';
import '../repositories/app_settings_repository.dart';
import 'sync_outbox.dart';

class SyncReport {
  const SyncReport({
    this.pushed = 0,
    this.pulled = 0,
    this.failed = 0,
    this.offline = false,
    this.noSession = false,
  });

  final int pushed;
  final int pulled;
  final int failed;
  final bool offline;
  final bool noSession;
}

/// Klien sinkronisasi offline-first gaya WhatsApp.
///
/// Perubahan lokal sudah tercatat di SQLite + `sync_outbox` sebelum fungsi ini
/// dipanggil. Push mengirim outbox per resource secara batch idempotent dengan
/// `clientId`, lalu pull menarik perubahan inkremental berbasis cursor
/// `updatedAt` dan menggabungkannya ke SQLite.
class SyncService {
  SyncService({
    required this.database,
    required this.api,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase database;
  final ApiClient api;
  final DateTime Function() _clock;

  String? _facilityId;

  Future<SyncReport> sync() async {
    if (!await api.hasSession) {
      return const SyncReport(noSession: true);
    }
    var pushed = 0;
    var failed = 0;
    try {
      final db = await database.open();
      final settings = AppSettingsRepository(database);
      _facilityId = _parseFacilityId(
        await settings.getValue(AppSettingsKeys.authSession),
      );
      final outbox = SyncOutboxRepository(db);

      for (final resource in SyncResources.pushOrder) {
        final result = await _pushResource(db, outbox, resource);
        pushed += result.pushed;
        failed += result.failed;
      }

      final pulled = await _pullAll(db, settings);
      return SyncReport(pushed: pushed, pulled: pulled, failed: failed);
    } on ApiNetworkException {
      return SyncReport(pushed: pushed, failed: failed, offline: true);
    }
  }

  Future<({int pushed, int failed})> _pushResource(
    Database db,
    SyncOutboxRepository outbox,
    String resource,
  ) async {
    var pushed = 0;
    var failed = 0;
    while (true) {
      final entries = await outbox.list(resource: resource, limit: 100);
      if (entries.isEmpty) break;
      final prepared =
          <({SyncOutboxEntry entry, Map<String, Object?> change})>[];
      for (final entry in entries) {
        final change = await _buildChange(db, entry);
        if (change == null) {
          await outbox.remove(entry.id);
          continue;
        }
        prepared.add((entry: entry, change: change));
      }
      if (prepared.isEmpty) continue;

      try {
        final response = await api.postJson(
          '/sync/push',
          body: <String, Object?>{
            'changes': prepared.map((item) => item.change).toList(),
          },
        );
        final results = (response is Map && response['results'] is List)
            ? response['results'] as List
            : const <Object?>[];
        final byClientId = <String, Map<String, Object?>>{};
        for (final item in results) {
          if (item is Map && item['clientId'] is String) {
            byClientId[item['clientId'] as String] = item.map(
              (key, value) => MapEntry(key.toString(), value),
            );
          }
        }
        for (final item in prepared) {
          final result = byClientId[item.entry.clientId];
          if (result != null) {
            await _applyPushResult(db, item.entry, result);
            await outbox.remove(item.entry.id);
            pushed++;
          } else {
            await _markEntryFailed(db, outbox, item.entry, 'Tidak ada hasil');
            failed++;
          }
        }
      } on ApiNetworkException {
        rethrow;
      } on ApiException catch (error) {
        if (error.statusCode == 401) {
          rethrow;
        }
        if (prepared.length == 1) {
          final entry = prepared.single.entry;
          await _markEntryFailed(db, outbox, entry, error.message);
          failed++;
          continue;
        }
        // Batch gagal because one invalid change: coba satu per satu agar
        // perubahan valid tetap tersinkron dan yang ditolak ditandai failed.
        for (final item in prepared) {
          try {
            final response = await api.postJson(
              '/sync/push',
              body: <String, Object?>{
                'changes': <Object?>[item.change],
              },
            );
            final results = (response is Map && response['results'] is List)
                ? response['results'] as List
                : const <Object?>[];
            final result = results.isNotEmpty && results.first is Map
                ? (results.first as Map).map(
                    (key, value) => MapEntry(key.toString(), value),
                  )
                : <String, Object?>{};
            await _applyPushResult(db, item.entry, result);
            await outbox.remove(item.entry.id);
            pushed++;
          } on ApiNetworkException {
            rethrow;
          } on ApiException catch (singleError) {
            await _markEntryFailed(db, outbox, item.entry, singleError.message);
            failed++;
          }
        }
      }
    }
    return (pushed: pushed, failed: failed);
  }

  Future<void> _markEntryFailed(
    Database db,
    SyncOutboxRepository outbox,
    SyncOutboxEntry entry,
    String message,
  ) async {
    await outbox.markPending(entry.id, error: message, incrementAttempts: true);
    final table = SyncResources.tableFor(entry.resource);
    if (table == null) return;
    await db.update(
      table,
      <String, Object?>{'sync_status': 'failed'},
      where: 'id = ?',
      whereArgs: <Object?>[entry.clientId],
    );
  }

  Future<void> _applyPushResult(
    Database db,
    SyncOutboxEntry entry,
    Map<String, Object?> result,
  ) async {
    final table = SyncResources.tableFor(entry.resource);
    if (table == null) return;
    final serverId = result['serverId'] as String?;
    final syncVersion = result['syncVersion'];
    await db.update(
      table,
      <String, Object?>{
        'remote_id': serverId,
        'sync_status': 'synced',
        if (syncVersion is int) 'sync_version': syncVersion,
      },
      where: 'id = ?',
      whereArgs: <Object?>[entry.clientId],
    );
  }

  Future<Map<String, Object?>?> _buildChange(
    Database db,
    SyncOutboxEntry entry,
  ) async {
    final table = SyncResources.tableFor(entry.resource);
    if (table == null) return null;
    final rows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: <Object?>[entry.clientId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final serverId = row['remote_id'] as String?;
    final operation = entry.operation == 'delete' ? 'delete' : 'upsert';
    final change = <String, Object?>{
      'resource': entry.resource,
      'clientId': entry.clientId,
      'operation': operation,
      'updatedAt': DateCodec.formatTimestamp(entry.updatedAt),
      if (serverId != null && serverId.isNotEmpty) 'serverId': serverId,
      if (operation == 'upsert')
        'data': await _buildPayload(db, entry.resource, row),
    };
    return change;
  }

  Future<Map<String, Object?>> _buildPayload(
    Database db,
    String resource,
    Map<String, Object?> row,
  ) async {
    switch (resource) {
      case SyncResources.patients:
        return <String, Object?>{
          'fullName': row['full_name'],
          'birthDate': _dateOnly(row['birth_date'] as String?),
          'gender': row['gender'],
          'bloodType': row['blood_type'],
          'allergies': row['allergies'],
          'municipality': row['municipality'],
          'postu': row['postu'],
          'suco': row['suco'],
          'aldeia': row['aldeia'],
          'phone': row['phone'],
          if (row['fingerprint_token'] != null)
            'fingerprintToken': row['fingerprint_token'],
          if (_facilityId != null) 'facilityId': _facilityId,
        };
      case SyncResources.medicalRecords:
        final patientId = await _remoteIdFor(
          db,
          DatabaseSchema.usersTable,
          row['patient_id'] as String,
        );
        return <String, Object?>{
          'patientId': patientId,
          'subjective': row['subjective'],
          'bloodPressureSystolic': row['blood_pressure_systolic'],
          'bloodPressureDiastolic': row['blood_pressure_diastolic'],
          'temperature': row['temperature'],
          'weight': row['weight'],
          'pulse': row['pulse'],
          'assessmentDiagnosis': row['assessment_diagnosis'],
          'treatmentPlan': row['treatment_plan'],
          'nextCheckupDate': _dateOnly(row['next_checkup_date'] as String?),
        };
      case SyncResources.prescriptions:
        final recordId = await _remoteIdFor(
          db,
          DatabaseSchema.medicalRecordsTable,
          row['medical_record_id'] as String,
        );
        final rawTimes = row['reminder_times'] as String?;
        return <String, Object?>{
          'medicalRecordId': recordId,
          'medicineName': row['medicine_name'],
          'dosage': row['dosage'],
          'frequencyPerDay': row['frequency_per_day'],
          'durationDays': row['duration_days'],
          'reminderTimes': rawTimes == null ? null : jsonDecode(rawTimes),
          'startDate': _dateOnly(row['start_date'] as String?),
        };
      case SyncResources.notifications:
        return <String, Object?>{
          'scheduledTime': row['scheduled_time'],
          'type': (row['type'] as String? ?? 'medication').toUpperCase(),
          'title': row['title'],
          'body': row['body'],
          'isCompleted': (row['is_completed'] as int? ?? 0) == 1,
        };
      case SyncResources.medicineStocks:
        return <String, Object?>{
          'medicineName': row['medicine_name'],
          'quantity': row['quantity'],
          'unit': row['unit'],
          'minimumQuantity': row['minimum_quantity'],
          if (_facilityId != null) 'facilityId': _facilityId,
        };
      case SyncResources.doctorSchedules:
        final doctorId = await _remoteIdFor(
          db,
          DatabaseSchema.usersTable,
          row['doctor_id'] as String,
        );
        return <String, Object?>{
          'doctorId': doctorId,
          'scheduleDate': _dateOnly(row['schedule_date'] as String?),
          'startTime': row['start_time'],
          'endTime': row['end_time'],
          'isPresent': (row['is_present'] as int? ?? 0) == 1,
          if (_facilityId != null) 'facilityId': _facilityId,
        };
    }
    return const <String, Object?>{};
  }

  Future<String> _remoteIdFor(
    DatabaseExecutor db,
    String table,
    String localId,
  ) async {
    final rows = await db.query(
      table,
      columns: <String>['remote_id'],
      where: 'id = ?',
      whereArgs: <Object?>[localId],
      limit: 1,
    );
    if (rows.isEmpty) return localId;
    final remote = rows.first['remote_id'] as String?;
    return (remote == null || remote.isEmpty) ? localId : remote;
  }

  Future<int> _pullAll(Database db, AppSettingsRepository settings) async {
    final cursor = await settings.getValue(AppSettingsKeys.syncCursor);
    final response = await api.postJson(
      '/sync/pull',
      body: <String, Object?>{
        if (cursor != null && cursor.isNotEmpty) 'since': cursor,
      },
    );
    if (response is! Map) return 0;
    final changesRaw = response['changes'];
    final changes = changesRaw is Map ? changesRaw : const <String, Object?>{};
    var pulled = 0;
    await db.transaction((txn) async {
      const order = <String>[
        SyncResources.patients,
        SyncResources.users,
        SyncResources.medicalRecords,
        SyncResources.prescriptions,
        SyncResources.notifications,
        SyncResources.medicineStocks,
        SyncResources.doctorSchedules,
      ];
      for (final resource in order) {
        final list = changes[resource];
        if (list is! List) continue;
        for (final item in list) {
          if (item is! Map) continue;
          final map = item.map((key, value) => MapEntry(key.toString(), value));
          final applied = await _applyServerRow(txn, resource, map);
          if (applied) pulled++;
        }
      }
    });
    final serverTime = response['serverTime'] as String?;
    if (serverTime != null && serverTime.isNotEmpty) {
      await settings.setValue(AppSettingsKeys.syncCursor, serverTime);
    }
    await settings.setValue(
      AppSettingsKeys.lastSyncAt,
      DateCodec.formatTimestamp(_clock().toUtc())!,
    );
    return pulled;
  }

  Future<bool> _applyServerRow(
    Transaction txn,
    String resource,
    Map<String, Object?> row,
  ) async {
    final serverId = row['id'] as String?;
    if (serverId == null) return false;
    final rawClientId = row['clientId'] as String?;
    final localId = (rawClientId != null && rawClientId.isNotEmpty)
        ? rawClientId
        : serverId;
    final table = SyncResources.tableFor(resource);
    if (table == null) return false;

    final existingRows = await txn.query(
      table,
      columns: <String>['id', 'sync_status'],
      where: 'id = ?',
      whereArgs: <Object?>[localId],
      limit: 1,
    );
    if (existingRows.isNotEmpty) {
      final localStatus = existingRows.first['sync_status'] as String?;
      if (localStatus == 'pending' || localStatus == 'failed') {
        return false;
      }
    }

    final meta = <String, Object?>{
      'client_id': localId,
      'remote_id': serverId,
      'sync_status': 'synced',
      'sync_version': (row['syncVersion'] as int?) ?? 0,
      'deleted_at': row['deletedAt'] as String?,
    };
    final updatedAt =
        (row['updatedAt'] as String?) ??
        DateCodec.formatTimestamp(_clock().toUtc())!;
    final createdAt = (row['createdAt'] as String?) ?? updatedAt;

    Map<String, Object?>? values;
    switch (resource) {
      case SyncResources.patients:
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'full_name': row['fullName'] ?? '',
          'birth_date': _dateOnly(row['birthDate'] as String?),
          'birth_year': row['birthYear'],
          'gender': row['gender'],
          'blood_type': row['bloodType'],
          'allergies': row['allergies'],
          'municipality': row['municipality'],
          'postu': row['postu'],
          'suco': row['suco'],
          'aldeia': row['aldeia'],
          'phone': row['phone'],
          'fingerprint_token': row['fingerprintToken'],
          'role': 'patient',
          'medical_license_no': null,
          'is_demo': 0,
          'created_at': createdAt,
          'updated_at': updatedAt,
        };
        if (existingRows.isNotEmpty) {
          values.remove('role');
          values.remove('is_demo');
          values.remove('created_at');
        } else {
          final existingFacility = await _facilityNameForPatient(txn, localId);
          values['facility_name'] = existingFacility;
        }
      case SyncResources.users:
        final parsedRole = ServerRole.tryParse(row['role'] as String?);
        if (parsedRole == null || parsedRole == ServerRole.patient) {
          return false;
        }
        final role = parsedRole.localRole;
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'full_name': row['fullName'] ?? '',
          'birth_date': null,
          'birth_year': null,
          'gender': null,
          'blood_type': null,
          'allergies': null,
          'municipality': null,
          'postu': null,
          'suco': null,
          'aldeia': null,
          'phone': row['phone'],
          'fingerprint_token': null,
          'role': role.dbValue,
          'medical_license_no': row['medicalLicenseNo'],
          'facility_name': existingRows.isEmpty
              ? null
              : (await _facilityNameForUser(txn, localId)),
          'is_demo': 0,
          'created_at': createdAt,
          'updated_at': updatedAt,
        };
        if (existingRows.isNotEmpty) {
          values = <String, Object?>{
            'id': localId,
            'full_name': values['full_name'],
            'phone': values['phone'],
            'role': values['role'],
            'medical_license_no': values['medical_license_no'],
            'client_id': localId,
            'remote_id': serverId,
            'sync_status': 'synced',
            'sync_version': values['sync_version'],
            'deleted_at': values['deleted_at'],
            'updated_at': updatedAt,
          };
        }
      case SyncResources.medicalRecords:
        final serverPatientId = row['patientId'] as String?;
        if (serverPatientId == null) return false;
        final localPatientId = await _findLocalId(
          txn,
          DatabaseSchema.usersTable,
          serverPatientId,
        );
        if (localPatientId == null) return false;
        final serverExaminerId = row['examinerId'] as String?;
        if (serverExaminerId == null) return false;
        final localExaminerId = await _ensureLocalExaminer(
          txn,
          serverExaminerId,
          row['examinerName'] as String? ?? '',
          row['examinerRole'] as String? ?? 'DOCTOR',
          row['facilityName'] as String?,
          updatedAt,
        );
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'patient_id': localPatientId,
          'examiner_id': localExaminerId,
          'examiner_name': row['examinerName'] ?? '',
          'examiner_role': ServerRole.toLocal(
            row['examinerRole'] as String?,
          ).dbValue,
          'facility_name': row['facilityName'] ?? '',
          'subjective': row['subjective'] ?? '',
          'blood_pressure_systolic': row['bloodPressureSystolic'],
          'blood_pressure_diastolic': row['bloodPressureDiastolic'],
          'temperature': row['temperature'],
          'weight': row['weight'],
          'pulse': row['pulse'],
          'assessment_diagnosis': row['assessmentDiagnosis'],
          'treatment_plan': row['treatmentPlan'],
          'next_checkup_date': _dateOnly(row['nextCheckupDate'] as String?),
          'created_at': createdAt,
          'updated_at': updatedAt,
        };
        final written = await _upsertRow(
          txn,
          table,
          values,
          existingRows.isNotEmpty,
        );
        if (!written) return false;
        final nested = row['prescriptions'];
        if (nested is List) {
          for (final item in nested) {
            if (item is Map) {
              await _applyServerRow(
                txn,
                SyncResources.prescriptions,
                item.map((k, v) => MapEntry(k.toString(), v)),
              );
            }
          }
        }
        return true;
      case SyncResources.prescriptions:
        final serverRecordId = row['medicalRecordId'] as String?;
        final serverPatientId = row['patientId'] as String?;
        if (serverRecordId == null || serverPatientId == null) return false;
        final localRecordId = await _findLocalId(
          txn,
          DatabaseSchema.medicalRecordsTable,
          serverRecordId,
        );
        final localPatientId = await _findLocalId(
          txn,
          DatabaseSchema.usersTable,
          serverPatientId,
        );
        if (localRecordId == null || localPatientId == null) return false;
        final reminders = row['reminderTimes'];
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'medical_record_id': localRecordId,
          'patient_id': localPatientId,
          'medicine_name': row['medicineName'] ?? '',
          'dosage': row['dosage'] ?? '',
          'frequency_per_day': row['frequencyPerDay'] ?? 1,
          'duration_days': row['durationDays'] ?? 1,
          'reminder_times': reminders is List ? jsonEncode(reminders) : null,
          'start_date': _dateOnly(row['startDate'] as String?),
          'created_at': createdAt,
          'updated_at': updatedAt,
        };
      case SyncResources.notifications:
        final serverPatientId = row['patientId'] as String?;
        if (serverPatientId == null) return false;
        final localPatientId = await _findLocalId(
          txn,
          DatabaseSchema.usersTable,
          serverPatientId,
        );
        if (localPatientId == null) return false;
        final prescriptionId = row['prescriptionId'] as String?;
        final localPrescriptionId = prescriptionId == null
            ? null
            : await _findLocalId(
                txn,
                DatabaseSchema.prescriptionsTable,
                prescriptionId,
              );
        final recordId = row['medicalRecordId'] as String?;
        final localRecordId = recordId == null
            ? null
            : await _findLocalId(
                txn,
                DatabaseSchema.medicalRecordsTable,
                recordId,
              );
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'user_id': localPatientId,
          'prescription_id': localPrescriptionId,
          'medical_record_id': localRecordId,
          'type': (row['type'] as String? ?? 'MEDICATION').toLowerCase(),
          'title': row['title'] ?? '',
          'body': row['body'] ?? '',
          'scheduled_time': row['scheduledTime'] ?? createdAt,
          'is_completed': (row['isCompleted'] == true) ? 1 : 0,
          'completed_at': row['completedAt'],
          'created_at': createdAt,
          'updated_at': updatedAt,
        };
      case SyncResources.medicineStocks:
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'medicine_name': row['medicineName'] ?? '',
          'quantity': row['quantity'] ?? 0,
          'unit': row['unit'] ?? '',
          'minimum_quantity': row['minimumQuantity'] ?? 0,
          'updated_at': updatedAt,
        };
      case SyncResources.doctorSchedules:
        final serverDoctorId = row['doctorId'] as String?;
        if (serverDoctorId == null) return false;
        final localDoctorId = await _ensureLocalDoctor(
          txn,
          serverDoctorId,
          updatedAt,
        );
        values = <String, Object?>{
          'id': localId,
          ...meta,
          'doctor_id': localDoctorId,
          'schedule_date': _dateOnly(row['scheduleDate'] as String?),
          'start_time': row['startTime'] ?? '08:00',
          'end_time': row['endTime'] ?? '09:00',
          'is_present': (row['isPresent'] == true) ? 1 : 0,
          'updated_at': updatedAt,
        };
    }
    if (values == null) return false;
    return _upsertRow(txn, table, values, existingRows.isNotEmpty);
  }

  Future<bool> _upsertRow(
    Transaction txn,
    String table,
    Map<String, Object?> values,
    bool exists,
  ) async {
    if (exists) {
      final updateValues = Map<String, Object?>.from(values)..remove('id');
      await txn.update(
        table,
        updateValues,
        where: 'id = ?',
        whereArgs: <Object?>[values['id']],
      );
      return true;
    }
    try {
      await txn.insert(table, values);
      return true;
    } on DatabaseException {
      return false;
    }
  }

  Future<String?> _findLocalId(
    DatabaseExecutor db,
    String table,
    String serverId,
  ) async {
    final rows = await db.query(
      table,
      columns: <String>['id'],
      where: 'remote_id = ?',
      whereArgs: <Object?>[serverId],
      limit: 1,
    );
    if (rows.isNotEmpty) return rows.first['id'] as String?;
    final byId = await db.query(
      table,
      columns: <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[serverId],
      limit: 1,
    );
    if (byId.isNotEmpty) return byId.first['id'] as String?;
    return null;
  }

  Future<String> _ensureLocalExaminer(
    DatabaseExecutor db,
    String serverId,
    String fullName,
    String serverRole,
    String? facilityName,
    String updatedAt,
  ) async {
    final existing = await _findLocalId(
      db,
      DatabaseSchema.usersTable,
      serverId,
    );
    if (existing != null) return existing;
    final role = ServerRole.toLocal(serverRole);
    final id = serverId;
    await db.insert(DatabaseSchema.usersTable, <String, Object?>{
      'id': id,
      'full_name': fullName.isEmpty ? 'Petugas Kesehatan' : fullName,
      'birth_date': null,
      'birth_year': null,
      'gender': null,
      'blood_type': null,
      'allergies': null,
      'municipality': null,
      'postu': null,
      'suco': null,
      'aldeia': null,
      'phone': null,
      'fingerprint_token': null,
      'role': role.dbValue,
      'medical_license_no': null,
      'facility_name': facilityName,
      'is_demo': 0,
      'created_at': updatedAt,
      'updated_at': updatedAt,
      'client_id': id,
      'remote_id': id,
      'sync_status': 'synced',
      'sync_version': 0,
      'deleted_at': null,
    });
    return id;
  }

  Future<String> _ensureLocalDoctor(
    DatabaseExecutor db,
    String serverId,
    String updatedAt,
  ) async {
    final existing = await _findLocalId(
      db,
      DatabaseSchema.usersTable,
      serverId,
    );
    if (existing != null) return existing;
    final id = serverId;
    await db.insert(DatabaseSchema.usersTable, <String, Object?>{
      'id': id,
      'full_name': 'Dokter',
      'birth_date': null,
      'birth_year': null,
      'gender': null,
      'blood_type': null,
      'allergies': null,
      'municipality': null,
      'postu': null,
      'suco': null,
      'aldeia': null,
      'phone': null,
      'fingerprint_token': null,
      'role': 'doctor',
      'medical_license_no': null,
      'facility_name': null,
      'is_demo': 0,
      'created_at': updatedAt,
      'updated_at': updatedAt,
      'client_id': id,
      'remote_id': id,
      'sync_status': 'synced',
      'sync_version': 0,
      'deleted_at': null,
    });
    return id;
  }

  Future<String?> _facilityNameForPatient(
    DatabaseExecutor db,
    String id,
  ) async {
    final rows = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['facility_name'],
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['facility_name'] as String?;
  }

  Future<String?> _facilityNameForUser(DatabaseExecutor db, String id) async {
    return _facilityNameForPatient(db, id);
  }

  static String? _dateOnly(String? raw) {
    if (raw == null || raw.length < 10) return null;
    return raw.substring(0, 10);
  }

  static String? _parseFacilityId(String? rawSession) {
    final session = AuthSessionJson.tryFacilityId(rawSession);
    return session;
  }
}

abstract final class AuthSessionJson {
  static String? tryFacilityId(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['facilityId'] is String) {
        return decoded['facilityId'] as String;
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
