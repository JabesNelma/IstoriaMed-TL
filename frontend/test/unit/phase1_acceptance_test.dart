import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> _dartFiles(String directory) {
  return Directory(directory)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList(growable: false);
}

void main() {
  group('penjaga kriteria penerimaan global fase 1', () {
    test('lapisan UI tidak menjalankan SQL langsung', () {
      final sqlPattern = RegExp(
        r'\brawQuery\b|\brawInsert\b|\brawUpdate\b|\brawDelete\b|'
        r'\.query\s*\(|\.insert\s*\(|\.update\s*\(|\.delete\s*\(|'
        r'\.execute\s*\(',
      );
      final offenders = <String>[];
      for (final directory in <String>['lib/features', 'lib/app']) {
        for (final file in _dartFiles(directory)) {
          if (sqlPattern.hasMatch(file.readAsStringSync())) {
            offenders.add(file.path);
          }
        }
      }
      expect(offenders, isEmpty);
    });

    test('Switch Role hanya aktif default pada debug/demo build', () {
      final source = File(
        'lib/features/profile/profile_page.dart',
      ).readAsStringSync();
      expect(source, contains('this.showRoleSwitcher = kDebugMode'));
      expect(source, contains('if (widget.showRoleSwitcher)'));
    });

    test('Reset Data Demo hanya tersedia di blok debug/demo', () {
      final source = File(
        'lib/features/profile/profile_page.dart',
      ).readAsStringSync();
      final guardedIndex = source.indexOf('if (widget.showRoleSwitcher)');
      expect(guardedIndex, greaterThanOrEqualTo(0));
      final guardedBlock = source.substring(guardedIndex);
      expect(guardedBlock, contains('_RoleSwitcherCard('));
      expect(guardedBlock, contains('_DemoResetCard('));
    });

    test('tidak ada pendaftaran tenaga medis mandiri', () {
      final registrationFeature = _dartFiles(
        'lib/features/patient_registration',
      ).map((file) => file.readAsStringSync()).join('\n');
      expect(
        registrationFeature,
        isNot(contains('role-option')),
        reason: 'Form pendaftaran tidak boleh memiliki pemilih role',
      );
      expect(registrationFeature, isNot(contains('UserRole.doctor')));
      expect(registrationFeature, isNot(contains('UserRole.nurse')));
      expect(registrationFeature, isNot(contains('UserRole.midwife')));

      final repository = File(
        'lib/data/repositories/user_repository.dart',
      ).readAsStringSync();
      expect(repository, contains('role: UserRole.patient'));
    });

    test('fitur Istoria tidak menyediakan edit atau hapus pemeriksaan', () {
      final istoriaFeature = _dartFiles(
        'lib/features/istoria',
      ).map((file) => file.readAsStringSync()).join('\n');
      for (final forbidden in <String>[
        'deleteById',
        'updateAuditMetadata',
        'Icons.edit',
        'Icons.delete',
      ]) {
        expect(istoriaFeature, isNot(contains(forbidden)), reason: forbidden);
      }
    });

    test('manifest Android hanya meminta izin yang diperlukan fase 2', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android.permission.INTERNET'));
      expect(
        manifest,
        isNot(contains('android.permission.ACCESS_NETWORK_STATE')),
      );
      final permissions = RegExp(
        r'<uses-permission\s+android:name="([^"]+)"',
      ).allMatches(manifest).map((m) => m.group(1)!).toSet();
      expect(
        permissions.difference(<String>{
          'android.permission.INTERNET',
          'android.permission.USE_BIOMETRIC',
          'android.permission.USE_FINGERPRINT',
        }),
        isEmpty,
      );
      expect(permissions, contains('android.permission.USE_BIOMETRIC'));
    });
  });
}
