import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/l10n/generated/app_localizations.dart';
import 'package:istoriamed_tl/features/patient_registration/patient_registration_validator.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('id'));
  final today = DateTime(2026, 12, 17);

  group('PatientRegistrationValidator', () {
    test('nama kosong atau whitespace ditolak', () {
      expect(
        PatientRegistrationValidator.validateFullName(l10n, ''),
        'Nama lengkap wajib diisi',
      );
      expect(
        PatientRegistrationValidator.validateFullName(l10n, '   '),
        'Nama lengkap wajib diisi',
      );
      expect(
        PatientRegistrationValidator.validateFullName(l10n, 'Ana'),
        isNull,
      );
    });

    test('tanggal lahir wajib diisi', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '',
        today: today,
      );
      expect(result.isValid, isFalse);
      expect(result.birthDate, isNull);
      expect(result.birthYear, isNull);
      expect(result.dateError, 'Tanggal lahir wajib diisi');
    });

    test('tanggal lahir valid dan tahun lahir diturunkan otomatis', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '1998-04-12',
        today: today,
      );
      expect(result.isValid, isTrue);
      expect(result.birthDate, DateTime(1998, 4, 12));
      expect(result.birthYear, 1998);
    });

    test('tanggal lahir di masa depan ditolak', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '2026-12-18',
        today: today,
      );
      expect(result.isValid, isFalse);
      expect(result.dateError, 'Tanggal lahir tidak boleh di masa depan');
    });

    test('tanggal lahir hari ini masih diterima', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '2026-12-17',
        today: today,
      );
      expect(result.isValid, isTrue);
      expect(result.birthYear, 2026);
    });

    test('format tanggal tidak valid ditolak', () {
      final wrongDate = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '20-02-2000',
        today: today,
      );
      expect(wrongDate.isValid, isFalse);
      expect(wrongDate.dateError, 'Format tanggal harus YYYY-MM-DD');

      final invalidCalendar = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '2000-02-31',
        today: today,
      );
      expect(invalidCalendar.isValid, isFalse);
      expect(invalidCalendar.dateError, 'Format tanggal harus YYYY-MM-DD');
    });

    test('normalizeOptionalText mengubah kosong menjadi null', () {
      expect(PatientRegistrationValidator.normalizeOptionalText(null), isNull);
      expect(PatientRegistrationValidator.normalizeOptionalText('  '), isNull);
      expect(
        PatientRegistrationValidator.normalizeOptionalText('  Dili '),
        'Dili',
      );
    });
  });
}
