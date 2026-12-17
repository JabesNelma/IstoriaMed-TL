import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/api/api_client.dart';
import 'package:istoriamed_tl/data/api/token_store.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/database/database_schema.dart';
import 'package:istoriamed_tl/data/database/seed/demo_seed_data.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/notification.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/doctor_schedule_repository.dart';
import 'package:istoriamed_tl/data/repositories/medicine_stock_repository.dart';
import 'package:istoriamed_tl/data/repositories/notification_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:istoriamed_tl/data/sync/sync_outbox.dart';
import 'package:istoriamed_tl/data/sync/sync_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Server sync palsu in-memory untuk menguji alur push/pull/offline.
class FakeSyncBackend {
  final Map<String, Map<String, Map<String, Object?>>> resources = {
    'patients': {},
    'users': {},
    'medical_records': {},
    'prescriptions': {},
    'notifications': {},
    'medicine_stocks': {},
    'doctor_schedules': {},
  };
  final List<Map<String, Object?>> pushCalls = [];
  bool offline = false;
  int? forcedErrorStatus;
  String? forcedErrorMessage;
  DateTime serverNow = DateTime.utc(2026, 12, 17, 9, 0);
  int _idCounter = 0;

  MockClient get client => MockClient((request) async {
    if (offline) {
      throw const SocketException('airplane mode');
    }
    final path = request.url.path;
    if (path == '/sync/push') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final changes = (body['changes'] as List).cast<Map<String, dynamic>>();
      pushCalls.addAll(changes);
      if (forcedErrorStatus != null) {
        return http.Response(
          jsonEncode({'message': forcedErrorMessage ?? 'Forbidden'}),
          forcedErrorStatus!,
        );
      }
      final results = <Map<String, Object?>>[];
      for (final change in changes) {
        final resource = change['resource'] as String;
        final clientId = change['clientId'] as String;
        final operation = change['operation'] as String? ?? 'upsert';
        final bucket = resources[resource]!;
        final existing = bucket[clientId];
        if (operation == 'delete') {
          if (existing == null) {
            results.add({
              'resource': resource,
              'clientId': clientId,
              'status': 'skipped',
            });
          } else {
            existing['deletedAt'] = serverNow.toIso8601String();
            existing['updatedAt'] = serverNow.toIso8601String();
            results.add({
              'resource': resource,
              'clientId': clientId,
              'status': 'deleted',
              'serverId': existing['id'],
              'syncVersion': 2,
            });
          }
          continue;
        }
        final data = (change['data'] as Map?)?.cast<String, Object?>() ?? {};
        if (existing == null) {
          final id = 'srv-$resource-${++_idCounter}';
          final row = <String, Object?>{
            ...data,
            'id': id,
            'clientId': clientId,
            'syncVersion': 1,
            'createdAt': serverNow.toIso8601String(),
            'updatedAt': serverNow.toIso8601String(),
          };
          bucket[clientId] = row;
          results.add({
            'resource': resource,
            'clientId': clientId,
            'status': 'created',
            'serverId': id,
            'syncVersion': 1,
          });
        } else {
          existing.addAll(data);
          existing['updatedAt'] = serverNow.toIso8601String();
          existing['syncVersion'] =
              ((existing['syncVersion'] as int?) ?? 1) + 1;
          results.add({
            'resource': resource,
            'clientId': clientId,
            'status': 'updated',
            'serverId': existing['id'],
            'syncVersion': existing['syncVersion'],
          });
        }
      }
      return http.Response(
        jsonEncode({
          'serverTime': serverNow.toIso8601String(),
          'results': results,
        }),
        200,
      );
    }
    if (path == '/sync/pull') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final since = body['since'] as String?;
      final sinceTime = since == null ? null : DateTime.parse(since);
      final changes = <String, List<Object?>>{};
      for (final entry in resources.entries) {
        changes[entry.key] = entry.value.values.where((row) {
          if (sinceTime == null) return true;
          final updated = DateTime.parse(row['updatedAt'] as String);
          return updated.isAfter(sinceTime);
        }).toList();
      }
      return http.Response(
        jsonEncode({
          'serverTime': serverNow.toIso8601String(),
          'changes': changes,
        }),
        200,
      );
    }
    return http.Response(jsonEncode({'message': 'not found'}), 404);
  });
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase database;
  late ActiveAccountController accountController;
  late MemoryTokenStore tokenStore;
  late FakeSyncBackend backend;
  late ApiClient api;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_sync_test_');
    database = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime.utc(2026, 12, 17, 9, 0),
    );
    await database.open();
    accountController = ActiveAccountController(database: database);
    await accountController.load();
    tokenStore = MemoryTokenStore();
    await tokenStore.write(
      const AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
    );
    backend = FakeSyncBackend();
    api = ApiClient(
      baseUrl: 'http://localhost:3000',
      httpClient: backend.client,
      tokenStore: tokenStore,
    );
    await api.loadTokens();
    await AppSettingsRepository(database).setValue(
      AppSettingsKeys.authSession,
      jsonEncode({
        'serverUserId': 'srv-admin',
        'serverRole': 'HOSPITAL_ADMIN',
        'localUserId': DemoSeedData.adminId,
        'fullName': DemoSeedData.adminName,
        'email': 'admin@example.com',
        'username': 'admin',
        'facilityId': 'facility-1',
        'facilityName': DemoSeedData.adminFacility,
      }),
    );
  });

  tearDown(() async {
    accountController.dispose();
    await database.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'offline write -> pending & outbox; online sync -> synced, retry no duplicate',
    () async {
      final users = UserRepository(database);
      final patient = await users.registerPatient(
        fullName: 'Pasien Offline',
        birthDate: DateTime(1995, 3, 4),
      );
      expect(patient.syncStatus, SyncStatus.pending);

      final db = await database.open();
      var outboxRows = await SyncOutboxRepository(db).list();
      expect(outboxRows, hasLength(1));
      expect(outboxRows.single.resource, 'patients');
      expect(outboxRows.single.clientId, patient.id);

      // Offline (airplane mode): tetap pending dan tidak hilang.
      backend.offline = true;
      final service = SyncService(database: database, api: api);
      final offlineReport = await service.sync();
      expect(offlineReport.offline, isTrue);
      final stillPending = await users.findById(patient.id);
      expect(stillPending!.syncStatus, SyncStatus.pending);
      expect(await SyncOutboxRepository(db).pendingCount(), 1);

      // Online: push dan status berubah menjadi synced.
      backend.offline = false;
      final report = await service.sync();
      expect(report.offline, isFalse);
      expect(report.pushed, greaterThanOrEqualTo(1));
      final synced = await users.findById(patient.id);
      expect(synced!.syncStatus, SyncStatus.synced);
      expect(await SyncOutboxRepository(db).pendingCount(), 0);
      expect(backend.resources['patients'], hasLength(1));
      expect(backend.pushCalls, hasLength(1));

      // Retry/dibuka ulang tidak menduplikasi data.
      await service.sync();
      expect(backend.resources['patients'], hasLength(1));
      expect(backend.pushCalls, hasLength(1));
    },
  );

  test('failed push (403) menandai status failed', () async {
    final users = UserRepository(database);
    final patient = await users.registerPatient(
      fullName: 'Pasien Ditolak',
      birthDate: DateTime(1990, 1, 1),
    );
    backend.forcedErrorStatus = 403;
    backend.forcedErrorMessage = 'Only admins can sync patient changes';
    final service = SyncService(database: database, api: api);
    final report = await service.sync();
    expect(report.failed, 1);
    final failed = await users.findById(patient.id);
    expect(failed!.syncStatus, SyncStatus.failed);
    final db = await database.open();
    final outbox = await SyncOutboxRepository(db).list(includeFailed: true);
    expect(outbox.first.lastError, contains('Only admins'));
  });

  test(
    'two-way sync: pull changes from another device updates SQLite',
    () async {
      backend.resources['patients']!['remote-patient-client'] = {
        'id': 'server-patient-1',
        'clientId': 'remote-patient-client',
        'fullName': 'Pasien Perangkat Lain',
        'birthDate': '1988-08-08',
        'birthYear': 1988,
        'gender': 'female',
        'phone': '70000001',
        'syncVersion': 2,
        'createdAt': '2026-12-17T08:00:00.000Z',
        'updatedAt': '2026-12-17T08:30:00.000Z',
        'deletedAt': null,
      };
      backend.resources['medical_records']!['remote-record-client'] = {
        'id': 'server-record-1',
        'clientId': 'remote-record-client',
        'patientId': 'server-patient-1',
        'examinerId': 'server-doctor-1',
        'examinerName': 'Dr. Remote',
        'examinerRole': 'DOCTOR',
        'facilityId': 'facility-1',
        'facilityName': 'HNGV Dili',
        'subjective': 'Keluhan dari perangkat lain',
        'assessmentDiagnosis': 'ISPA',
        'syncVersion': 1,
        'createdAt': '2026-12-17T08:10:00.000Z',
        'updatedAt': '2026-12-17T08:10:00.000Z',
        'deletedAt': null,
        'prescriptions': [
          {
            'id': 'server-rx-1',
            'clientId': 'remote-rx-client',
            'medicalRecordId': 'server-record-1',
            'patientId': 'server-patient-1',
            'medicineName': 'Paracetamol',
            'dosage': '500mg',
            'frequencyPerDay': 3,
            'durationDays': 3,
            'reminderTimes': ['08:00'],
            'startDate': '2026-12-17',
            'syncVersion': 1,
            'createdAt': '2026-12-17T08:10:00.000Z',
            'updatedAt': '2026-12-17T08:10:00.000Z',
            'deletedAt': null,
          },
        ],
      };
      backend.resources['notifications']!['remote-notif-client'] = {
        'id': 'server-notif-1',
        'clientId': 'remote-notif-client',
        'patientId': 'server-patient-1',
        'userId': 'server-user-1',
        'type': 'MEDICATION',
        'title': 'Pengingat obat',
        'body': 'Minum Paracetamol',
        'scheduledTime': '2026-12-17T08:00:00.000Z',
        'isCompleted': false,
        'syncVersion': 1,
        'createdAt': '2026-12-17T08:10:00.000Z',
        'updatedAt': '2026-12-17T08:10:00.000Z',
        'deletedAt': null,
      };

      final service = SyncService(database: database, api: api);
      final report = await service.sync();
      expect(report.pulled, greaterThanOrEqualTo(3));

      final db = await database.open();
      final patientRows = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: ['remote-patient-client'],
      );
      expect(patientRows, hasLength(1));
      expect(patientRows.single['full_name'], 'Pasien Perangkat Lain');
      expect(patientRows.single['sync_status'], 'synced');
      expect(patientRows.single['remote_id'], 'server-patient-1');

      final records = await db.query(
        'medical_records',
        where: 'id = ?',
        whereArgs: ['remote-record-client'],
      );
      expect(records, hasLength(1));
      expect(records.single['patient_id'], 'remote-patient-client');
      expect(records.single['sync_status'], 'synced');

      final rxs = await db.query(
        'prescriptions',
        where: 'id = ?',
        whereArgs: ['remote-rx-client'],
      );
      expect(rxs, hasLength(1));
      expect(rxs.single['medical_record_id'], 'remote-record-client');

      final notifs = await db.query(
        'notifications',
        where: 'id = ?',
        whereArgs: ['remote-notif-client'],
      );
      expect(notifs, hasLength(1));
      expect(notifs.single['user_id'], 'remote-patient-client');

      // Perubahan inkremental dari perangkat lain masuk lewat pull berikutnya.
      backend.serverNow = DateTime.utc(2026, 12, 17, 10, 0);
      backend.resources['patients']!['remote-patient-client']!['fullName'] =
          'Pasien Diperbarui';
      backend.resources['patients']!['remote-patient-client']!['updatedAt'] =
          '2026-12-17T10:00:00.000Z';
      final second = await service.sync();
      expect(second.pulled, greaterThanOrEqualTo(1));
      final updated = await UserRepository(
        database,
      ).findById('remote-patient-client');
      expect(updated!.fullName, 'Pasien Diperbarui');
    },
  );

  test(
    'local admin stock & schedule entries sync and local notifications sync',
    () async {
      final stock = await MedicineStockRepository(database).createStock(
        medicineName: 'Amoxicillin',
        quantity: 10,
        unit: 'box',
        minimumQuantity: 2,
      );
      final schedule = await DoctorScheduleRepository(database).createSchedule(
        doctorId: DemoSeedData.doctorId,
        scheduleDate: DateTime(2026, 12, 18),
        startTime: '08:00',
        endTime: '12:00',
        isPresent: true,
      );
      final db = await database.open();
      // Siapkan pasien lokal untuk notifikasi.
      final patient = await UserRepository(database).registerPatient(
        fullName: 'Pasien Notif',
        birthDate: DateTime(1992, 2, 2),
      );
      final notification = Notification(
        id: 'notif-offline-1',
        userId: patient.id,
        type: NotificationType.medication,
        title: 'Obat',
        body: 'Minum obat',
        scheduledTime: DateTime.utc(2026, 12, 18, 1),
        isCompleted: false,
        createdAt: DateTime.utc(2026, 12, 17, 9),
      );
      await NotificationRepository(database).insert(notification);
      expect(await SyncOutboxRepository(db).pendingCount(), 4);

      final service = SyncService(database: database, api: api);
      await service.sync();
      expect(await SyncOutboxRepository(db).pendingCount(), 0);
      expect(backend.resources['medicine_stocks'], hasLength(1));
      expect(backend.resources['doctor_schedules'], hasLength(1));
      expect(backend.resources['notifications'], hasLength(1));

      final syncedStock = await MedicineStockRepository(
        database,
      ).findById(stock.id);
      expect(syncedStock!.syncStatus, SyncStatus.synced);
      final syncedSchedule = await DoctorScheduleRepository(
        database,
      ).findById(schedule.id);
      expect(syncedSchedule!.syncStatus, SyncStatus.synced);
      final syncedNotif = await NotificationRepository(
        database,
      ).findById(notification.id);
      expect(syncedNotif!.syncStatus, SyncStatus.synced);
    },
  );

  test('pull tombstone soft-delete menyembunyikan data lokal', () async {
    backend.resources['medicine_stocks']!['stock-deleted'] = {
      'id': 'server-stock-deleted',
      'clientId': 'stock-deleted',
      'medicineName': 'Obat Dihapus',
      'quantity': 0,
      'unit': 'box',
      'minimumQuantity': 0,
      'syncVersion': 2,
      'createdAt': '2026-12-17T08:00:00.000Z',
      'updatedAt': '2026-12-17T09:00:00.000Z',
      'deletedAt': '2026-12-17T09:00:00.000Z',
    };
    await SyncService(database: database, api: api).sync();
    expect(await MedicineStockRepository(database).listAll(), isEmpty);
    final db = await database.open();
    final raw = await db.query(
      DatabaseSchema.medicineStocksTable,
      where: 'id = ?',
      whereArgs: ['stock-deleted'],
    );
    expect(raw, hasLength(1));
    expect(raw.single['deleted_at'], isNotNull);
  });
}
