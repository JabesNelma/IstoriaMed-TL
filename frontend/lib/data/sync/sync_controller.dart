import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../database/app_database.dart';
import 'sync_outbox.dart';
import 'sync_service.dart';

enum SyncState { idle, syncing, success, offline, error }

class SyncController extends ChangeNotifier {
  SyncController({
    required this.database,
    required this.api,
    DateTime Function()? clock,
    this.listenToWrites = true,
  }) : service = SyncService(database: database, api: api, clock: clock) {
    if (listenToWrites) {
      _subscription = database.writes.listen((_) {
        unawaited(syncNow());
      });
    }
  }

  final AppDatabase database;
  final ApiClient api;
  final SyncService service;
  final bool listenToWrites;
  StreamSubscription<void>? _subscription;

  SyncState _state = SyncState.idle;
  bool _syncing = false;
  int _pendingCount = 0;
  DateTime? _lastSyncAt;
  String? _lastError;

  SyncState get state => _state;
  bool get isSyncing => _syncing;
  int get pendingCount => _pendingCount;
  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastError => _lastError;

  Future<void> refreshPendingCount() async {
    try {
      final db = await database.open();
      _pendingCount = await SyncOutboxRepository(db).pendingCount();
      notifyListeners();
    } catch (_) {
      // abaikan bila database belum siap
    }
  }

  Future<SyncReport> syncNow() async {
    if (_syncing) return const SyncReport();
    _syncing = true;
    _state = SyncState.syncing;
    _lastError = null;
    notifyListeners();
    try {
      final report = await service.sync();
      await refreshPendingCount();
      if (report.noSession) {
        _state = SyncState.idle;
      } else if (report.offline) {
        _state = SyncState.offline;
      } else if (report.failed > 0) {
        _state = SyncState.error;
        _lastError = '${report.failed} perubahan ditolak server';
      } else {
        _state = SyncState.success;
        _lastSyncAt = DateTime.now();
      }
      return report;
    } on ApiNetworkException {
      _state = SyncState.offline;
      await refreshPendingCount();
      return const SyncReport(offline: true);
    } on ApiException catch (error) {
      _state = SyncState.error;
      _lastError = error.message;
      await refreshPendingCount();
      return const SyncReport(failed: 1);
    } catch (error) {
      _state = SyncState.error;
      _lastError = error.toString();
      await refreshPendingCount();
      return const SyncReport(failed: 1);
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
