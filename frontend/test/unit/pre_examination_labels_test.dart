import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/features/examination/pre_examination_labels.dart';

void main() {
  group('PreExaminationLabels.classifyAllergy', () {
    test('NULL dan teks kosong diklasifikasikan belum diketahui', () {
      expect(
        PreExaminationLabels.classifyAllergy(null).status,
        AllergyStatus.unknown,
      );
      expect(
        PreExaminationLabels.classifyAllergy('   ').status,
        AllergyStatus.unknown,
      );
    });

    test(
      'pernyataan eksplisit tidak ada alergi dibedakan dari belum diketahui',
      () {
        final summary = PreExaminationLabels.classifyAllergy(
          'Tidak ada alergi yang diketahui (demo)',
        );
        expect(summary.status, AllergyStatus.noneKnown);
        expect(summary.isWarning, isFalse);
      },
    );

    test('alergi tercatat menjadi peringatan', () {
      final summary = PreExaminationLabels.classifyAllergy('Penicillin (demo)');
      expect(summary.status, AllergyStatus.recorded);
      expect(summary.isWarning, isTrue);
      expect(summary.text, 'Penicillin (demo)');
    });
  });
}
