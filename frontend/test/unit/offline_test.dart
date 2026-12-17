import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('jaminan offline-first fase 1', () {
    test('AndroidManifest tidak meminta izin jaringan', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();

      expect(manifest, isNot(contains('android.permission.INTERNET')));
      expect(
        manifest,
        isNot(contains('android.permission.ACCESS_NETWORK_STATE')),
      );
      final permissions = RegExp(
        r'<uses-permission\s+android:name="([^"]+)"',
      ).allMatches(manifest).map((m) => m.group(1)!).toList();
      expect(permissions.toSet(), <String>{
        'android.permission.USE_BIOMETRIC',
        'android.permission.USE_FINGERPRINT',
      });
    });

    test('pubspec tidak menambahkan dependensi jaringan', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      const networkPackages = <String>[
        'http:',
        'dio:',
        'connectivity_plus:',
        'cloud_firestore:',
        'firebase_core:',
        'supabase_flutter:',
        'graphql_flutter:',
        'web_socket_channel:',
      ];
      for (final package in networkPackages) {
        expect(
          pubspec,
          isNot(contains(RegExp('^\\s*$package', multiLine: true))),
          reason: package,
        );
      }
    });

    test('source lib tidak memuat import atau panggilan jaringan', () {
      final offenders = <String>[];
      final pattern = RegExp(
        r'dart:io|package:http/|package:dio/|HttpClient|Socket\.connect|'
        r'connectivity_plus|cloud_firestore|firebase_core|supabase',
      );
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        if (pattern.hasMatch(entity.readAsStringSync())) {
          offenders.add(entity.path);
        }
      }
      expect(offenders, isEmpty);
    });
  });
}
