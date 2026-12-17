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

    test('tanggal lahir atau tahun lahir wajib diisi minimal salah satu', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '',
        birthYearText: '',
        today: today,
      );
      expect(result.isValid, isFalse);
      expect(result.groupError, 'Isi tanggal lahir atau tahun lahir');
    });

    test('tanggal lahir valid dan tahun lahir diturunkan dari tanggal', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '1998-04-12',
        birthYearText: '',
        today: today,
      );
      expect(result.isValid, isTrue);
      expect(result.birthDate, DateTime(1998, 4, 12));
      expect(result.birthYear, 1998);
    });

    test('tahun lahir saja valid', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '',
        birthYearText: '1954',
        today: today,
      );
      expect(result.isValid, isTrue);
      expect(result.birthDate, isNull);
      expect(result.birthYear, 1954);
    });

    test('tanggal lahir di masa depan ditolak', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '2026-12-18',
        birthYearText: '',
        today: today,
      );
      expect(result.isValid, isFalse);
      expect(result.dateError, 'Tanggal lahir tidak boleh di masa depan');
    });

    test('tanggal lahir hari ini masih diterima', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '2026-12-17',
        birthYearText: '',
        today: today,
      );
      expect(result.isValid, isTrue);
    });

    test('tahun lahir di masa depan ditolak', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '',
        birthYearText: '2027',
        today: today,
      );
      expect(result.isValid, isFalse);
      expect(result.yearError, 'Tahun lahir tidak boleh di masa depan');
    });

    test('format tanggal dan tahun lahir tidak valid ditolak', () {
      final wrongDate = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '20-02-2000',
        birthYearText: '',
        today: today,
      );
      expect(wrongDate.dateError, 'Format tanggal harus YYYY-MM-DD');

      final invalidCalendar = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '2000-02-31',
        birthYearText: '',
        today: today,
      );
      expect(invalidCalendar.dateError, 'Format tanggal harus YYYY-MM-DD');

      final wrongYear = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '',
        birthYearText: '98',
        today: today,
      );
      expect(wrongYear.yearError, 'Tahun lahir harus 4 digit (1900–2200)');

      final outOfRange = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '',
        birthYearText: '1850',
        today: today,
      );
      expect(outOfRange.yearError, 'Tahun lahir harus di antara 1900 dan 2200');
    });

    test('tahun lahir yang tidak sesuai dengan tanggal lahir ditolak', () {
      final result = PatientRegistrationValidator.validateBirthInput(
        l10n: l10n,
        birthDateText: '1998-04-12',
        birthYearText: '1999',
        today: today,
      );
      expect(result.isValid, isFalse);
      expect(result.yearError, 'Tahun lahir tidak sesuai dengan tanggal lahir');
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
