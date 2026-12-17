import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/l10n/generated/app_localizations.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/features/examination/soap_assessment_plan_validator.dart';

SoapAssessmentPlanValidationResult _validate({
  UserRole role = UserRole.doctor,
  String quickDiagnosis = '',
  String freeDiagnosis = '',
  String treatmentPlan = '',
  List<SoapPrescriptionInput> prescriptions = const <SoapPrescriptionInput>[],
  String nextCheckupDate = '',
  DateTime? examinationDate,
}) {
  return SoapAssessmentPlanValidator.validate(
    l10n: _l10n,
    role: role,
    quickDiagnosis: quickDiagnosis,
    freeDiagnosisText: freeDiagnosis,
    treatmentPlanText: treatmentPlan,
    prescriptions: prescriptions,
    nextCheckupDateText: nextCheckupDate,
    examinationDate: examinationDate ?? DateTime(2026, 12, 17),
  );
}

SoapPrescriptionInput _prescription({
  String medicine = 'Paracetamol',
  String dosage = '500 mg 3x sehari',
  String frequency = '3',
  String duration = '5',
  String reminderTimes = '08:00, 20:00',
}) {
  return SoapPrescriptionInput(
    medicineName: medicine,
    dosage: dosage,
    frequencyText: frequency,
    durationText: duration,
    reminderTimesText: reminderTimes,
  );
}

final _l10n = lookupAppLocalizations(const Locale('id'));

void main() {
  group('SoapAssessmentPlanValidator', () {
    test('diagnosis cepat mencakup tujuh pilihan roadmap', () {
      expect(SoapAssessmentPlanValidator.quickDiagnoses, <String>[
        'ISPA',
        'Malaria',
        'TB',
        'Hipertensi',
        'Diabetes',
        'Diare',
        'Demam Berdarah',
      ]);
    });

    test('field A/P opsional untuk dokter', () {
      final result = _validate();
      expect(result.isValid, isTrue);
      expect(result.hasErrors, isFalse);
      final data = result.data!;
      expect(data.assessmentDiagnosis, isNull);
      expect(data.treatmentPlan, isNull);
      expect(data.prescriptions, isEmpty);
      expect(data.nextCheckupDate, isNull);
    });

    test('diagnosis cepat dan bebas tersimpan', () {
      final quick = _validate(quickDiagnosis: 'ISPA');
      expect(quick.isValid, isTrue);
      expect(quick.data!.assessmentDiagnosis, 'ISPA');

      final free = _validate(freeDiagnosis: 'Gastroenteritis akut');
      expect(free.isValid, isTrue);
      expect(free.data!.assessmentDiagnosis, 'Gastroenteritis akut');

      final both = _validate(
        quickDiagnosis: 'Malaria',
        freeDiagnosis: 'Malaria falciparum',
      );
      expect(both.data!.assessmentDiagnosis, 'Malaria; Malaria falciparum');
    });

    test('pilihan diagnosis cepat tidak dikenal ditolak', () {
      final result = _validate(quickDiagnosis: 'Diagnosis karangan');
      expect(result.isValid, isFalse);
      expect(result.quickDiagnosisError, isNotNull);
    });

    test('perawat dan bidan tidak dapat menulis A/P', () {
      for (final role in [UserRole.nurse, UserRole.midwife]) {
        final result = _validate(
          role: role,
          quickDiagnosis: 'ISPA',
          freeDiagnosis: 'Diagnosis bebas',
          treatmentPlan: 'Rencana',
          prescriptions: [_prescription()],
          nextCheckupDate: '2026-12-20',
        );
        expect(result.isValid, isTrue);
        expect(result.hasErrors, isFalse);
        final data = result.data!;
        expect(data.assessmentDiagnosis, isNull);
        expect(data.treatmentPlan, isNull);
        expect(data.prescriptions, isEmpty);
        expect(data.nextCheckupDate, isNull);
        expect(data.isEmpty, isTrue);
      }
    });

    test('perawat/bidan tetap tidak menulis A/P meski input resep rusak', () {
      final result = _validate(
        role: UserRole.nurse,
        prescriptions: [_prescription(frequency: '-1')],
        nextCheckupDate: '2020-01-01',
      );
      expect(result.isValid, isTrue);
      expect(result.data!.isEmpty, isTrue);
    });

    test('item resep kosong diabaikan', () {
      final result = _validate(
        prescriptions: const [
          SoapPrescriptionInput(
            medicineName: '   ',
            dosage: '',
            frequencyText: '',
            durationText: '',
            reminderTimesText: '',
          ),
        ],
      );
      expect(result.isValid, isTrue);
      expect(result.prescriptionValidations.single.isBlank, isTrue);
      expect(result.data!.prescriptions, isEmpty);
    });

    test('resep valid tersimpan lengkap', () {
      final result = _validate(
        prescriptions: [_prescription()],
        treatmentPlan: 'Istirahat cukup',
      );
      expect(result.isValid, isTrue);
      final data = result.data!;
      expect(data.treatmentPlan, 'Istirahat cukup');
      expect(data.prescriptions, hasLength(1));
      final prescription = data.prescriptions.single;
      expect(prescription.medicineName, 'Paracetamol');
      expect(prescription.dosage, '500 mg 3x sehari');
      expect(prescription.frequencyPerDay, 3);
      expect(prescription.durationDays, 5);
      expect(prescription.reminderTimes, ['08:00', '20:00']);
    });

    test('frekuensi dan durasi resep harus bilangan bulat positif', () {
      for (final invalid in ['0', '-2', '1.5', 'abc', '']) {
        final result = _validate(
          prescriptions: [_prescription(frequency: invalid, duration: invalid)],
        );
        expect(result.isValid, isFalse, reason: 'input: $invalid');
        final validation = result.prescriptionValidations.single;
        expect(validation.errors.frequencyError, isNotNull);
        expect(validation.errors.durationError, isNotNull);
      }

      final zero = _validate(
        prescriptions: [_prescription(frequency: '0', duration: '0')],
      );
      final zeroErrors = zero.prescriptionValidations.single.errors;
      expect(zeroErrors.frequencyError, 'Nilai harus lebih dari 0');
      expect(zeroErrors.durationError, 'Nilai harus lebih dari 0');
    });

    test('nama obat, dosis, dan waktu pengingat divalidasi', () {
      final result = _validate(
        prescriptions: [
          _prescription(medicine: '', dosage: '  ', reminderTimes: '25:00'),
        ],
      );
      expect(result.isValid, isFalse);
      final errors = result.prescriptionValidations.single.errors;
      expect(errors.medicineNameError, isNotNull);
      expect(errors.dosageError, isNotNull);
      expect(errors.reminderTimesError, isNotNull);
    });

    test('tanggal kontrol lampau ditolak, hari ini dan mendatang diterima', () {
      final past = _validate(nextCheckupDate: '2026-12-16');
      expect(past.isValid, isFalse);
      expect(past.nextCheckupDateError, contains('tidak boleh lebih awal'));

      final today = _validate(nextCheckupDate: '2026-12-17');
      expect(today.isValid, isTrue);
      expect(today.data!.nextCheckupDate, DateTime(2026, 12, 17));

      final future = _validate(nextCheckupDate: '2027-01-05');
      expect(future.isValid, isTrue);
      expect(future.data!.nextCheckupDate, DateTime(2027, 1, 5));
    });

    test('format tanggal kontrol tidak valid ditolak', () {
      final result = _validate(nextCheckupDate: '17-12-2026');
      expect(result.isValid, isFalse);
      expect(result.nextCheckupDateError, isNotNull);
    });
  });
}
