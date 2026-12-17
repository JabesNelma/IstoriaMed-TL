import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('jaminan integrasi fase 2 dan offline-first', () {
    test('AndroidManifest meminta izin INTERNET untuk sinkronisasi', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android.permission.INTERNET'));
      expect(manifest, contains('android:usesCleartextTraffic="true"'));
      expect(
        manifest,
        isNot(contains('android.permission.ACCESS_NETWORK_STATE')),
      );
    });

    test('pubspec memuat klien HTTP dan secure storage', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains(RegExp(r'^\s*http:', multiLine: true)));
      expect(
        pubspec,
        contains(RegExp(r'^\s*flutter_secure_storage:', multiLine: true)),
      );
      expect(pubspec, contains('version: 0.3.1+25'));
    });

    test('konfigurasi API base URL dan sync offline-first tersedia', () {
      final config = File('lib/core/config/app_config.dart').readAsStringSync();
      expect(config, contains('API_BASE_URL'));
      expect(config, contains('DEMO_MODE'));
      final service = File(
        'lib/data/sync/sync_service.dart',
      ).readAsStringSync();
      expect(service, contains('/sync/push'));
      expect(service, contains('/sync/pull'));
      final outbox = File('lib/data/sync/sync_outbox.dart').readAsStringSync();
      expect(outbox, contains('SyncOutboxRepository'));
    });
  });
}
