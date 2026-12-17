import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/l10n/generated/app_localizations.dart';
import 'package:istoriamed_tl/features/examination/soap_form_labels.dart';
import 'package:istoriamed_tl/features/examination/soap_validator.dart';

SoapValidationResult _validate({
  String subjective = 'Demam dan batuk',
  String detail = '',
  String systolic = '',
  String diastolic = '',
  String temperature = '',
  String weight = '',
  String pulse = '',
}) {
  return SoapValidator.validate(
    l10n: _l10n,
    subjectiveText: subjective,
    subjectiveDetailText: detail,
    systolicText: systolic,
    diastolicText: diastolic,
    temperatureText: temperature,
    weightText: weight,
    pulseText: pulse,
  );
}

final _l10n = lookupAppLocalizations(const Locale('id'));

void main() {
  group('SoapValidator', () {
    test('keluhan utama wajib diisi', () {
      final empty = _validate(subjective: '   ');
      expect(empty.hasErrors, isTrue);
      expect(empty.subjectiveError, 'Keluhan utama wajib diisi');
      expect(empty.data, isNull);

      expect(_validate(subjective: '').subjectiveError, isNotNull);
    });

    test('field opsional boleh kosong', () {
      final result = _validate(subjective: '  Batuk kering  ');
      expect(result.isValid, isTrue);
      expect(result.hasErrors, isFalse);
      expect(result.extremeWarnings, isEmpty);

      final data = result.data!;
      expect(data.subjective, 'Batuk kering');
      expect(data.subjectiveDetail, isNull);
      expect(data.bloodPressureSystolic, isNull);
      expect(data.bloodPressureDiastolic, isNull);
      expect(data.temperature, isNull);
      expect(data.weight, isNull);
      expect(data.pulse, isNull);
    });

    test('mem-parsing nilai valid dan koma desimal', () {
      final result = _validate(
        subjective: 'Demam',
        detail: 'Sejak dua hari',
        systolic: '120',
        diastolic: '80',
        temperature: '36,5',
        weight: '62.4',
        pulse: '78',
      );
      expect(result.hasErrors, isFalse);
      expect(result.extremeWarnings, isEmpty);

      final data = result.data!;
      expect(data.subjective, 'Demam');
      expect(data.subjectiveDetail, 'Sejak dua hari');
      expect(data.combinedSubjective, 'Demam\n\nSejak dua hari');
      expect(data.bloodPressureSystolic, 120);
      expect(data.bloodPressureDiastolic, 80);
      expect(data.temperature, 36.5);
      expect(data.weight, 62.4);
      expect(data.pulse, 78);
    });

    test('nilai non-numerik ditolak pada tiap field', () {
      expect(_validate(systolic: 'abc').systolicError, isNotNull);
      expect(_validate(diastolic: 'abc').diastolicError, isNotNull);
      expect(_validate(temperature: 'abc').temperatureError, isNotNull);
      expect(_validate(weight: 'abc').weightError, isNotNull);
      expect(_validate(pulse: 'abc').pulseError, isNotNull);
    });

    test('nilai negatif dan nol ditolak', () {
      final negative = _validate(
        systolic: '-120',
        diastolic: '-80',
        temperature: '-36.5',
        weight: '-60',
        pulse: '-70',
      );
      expect(negative.hasErrors, isTrue);
      expect(negative.systolicError, 'Nilai tidak boleh negatif');
      expect(negative.diastolicError, 'Nilai tidak boleh negatif');
      expect(negative.temperatureError, 'Nilai tidak boleh negatif');
      expect(negative.weightError, 'Nilai tidak boleh negatif');
      expect(negative.pulseError, 'Nilai tidak boleh negatif');
      expect(negative.data, isNull);

      final zero = _validate(
        systolic: '0',
        diastolic: '0',
        temperature: '0',
        weight: '0',
        pulse: '0',
      );
      expect(zero.hasErrors, isTrue);
      expect(zero.systolicError, 'Nilai harus lebih dari 0');
      expect(zero.pulseError, 'Nilai harus lebih dari 0');
    });

    test('tekanan darah dan denyut nadi harus bilangan bulat', () {
      final result = _validate(
        systolic: '120.5',
        diastolic: '80.2',
        pulse: '70.5',
      );
      expect(result.systolicError, 'Harus berupa bilangan bulat');
      expect(result.diastolicError, 'Harus berupa bilangan bulat');
      expect(result.pulseError, 'Harus berupa bilangan bulat');
    });

    test('nilai ekstrem ditandai tanpa mengoreksi nilai', () {
      final result = _validate(
        subjective: 'Kondisi berat',
        systolic: '300',
        diastolic: '20',
        temperature: '45',
        weight: '400',
        pulse: '10',
      );
      expect(result.hasErrors, isFalse);
      expect(result.requiresExtremeConfirmation, isTrue);
      expect(result.extremeWarnings, hasLength(5));

      final fields = result.extremeWarnings
          .map((warning) => warning.field)
          .toSet();
      expect(fields, {
        SoapVitalField.systolic,
        SoapVitalField.diastolic,
        SoapVitalField.temperature,
        SoapVitalField.weight,
        SoapVitalField.pulse,
      });

      // Nilai asli dipertahankan (tidak dikoreksi otomatis).
      final data = result.data!;
      expect(data.bloodPressureSystolic, 300);
      expect(data.bloodPressureDiastolic, 20);
      expect(data.temperature, 45);
      expect(data.weight, 400);
      expect(data.pulse, 10);

      final systolicWarning = result.extremeWarnings.firstWhere(
        (warning) => warning.field == SoapVitalField.systolic,
      );
      expect(
        SoapFormLabels(_l10n).extremeWarning(systolicWarning),
        'Tekanan darah sistolik (300 mmHg) di luar rentang wajar 60–250 mmHg.',
      );
    });

    test('nilai pada batas rentang wajar tidak memerlukan konfirmasi', () {
      final result = _validate(
        systolic: '250',
        diastolic: '30',
        temperature: '43',
        weight: '300',
        pulse: '220',
      );
      expect(result.isValid, isTrue);
      expect(result.extremeWarnings, isEmpty);
      expect(result.requiresExtremeConfirmation, isFalse);
    });
  });
}
