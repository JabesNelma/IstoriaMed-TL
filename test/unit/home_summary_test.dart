import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/data/models/home_summary.dart';

void main() {
  group('AllergyStatus', () {
    test('null dan kosong dianggap belum diketahui', () {
      expect(AllergyStatus.fromRaw(null), AllergyStatus.unknown);
      expect(AllergyStatus.fromRaw(''), AllergyStatus.unknown);
      expect(AllergyStatus.fromRaw('   '), AllergyStatus.unknown);
    });

    test('catatan "tidak ada alergi" dibedakan dari belum diketahui', () {
      expect(
        AllergyStatus.fromRaw('Tidak ada alergi yang diketahui (demo)'),
        AllergyStatus.none,
      );
      expect(AllergyStatus.fromRaw('Tidak ada alergi'), AllergyStatus.none);
      expect(AllergyStatus.fromRaw('No known allergies'), AllergyStatus.none);
    });

    test('alergi yang tercatat terdeteksi sebagai recorded', () {
      expect(
        AllergyStatus.fromRaw('Penicillin (demo)'),
        AllergyStatus.recorded,
      );
      expect(
        AllergyStatus.fromRaw('Alergi kacang dan seafood'),
        AllergyStatus.recorded,
      );
    });
  });

  test('HomeSummary.empty tidak memiliki jadwal', () {
    const summary = HomeSummary.empty();
    expect(summary.medicationDoses, isEmpty);
    expect(summary.hasScheduledDosesToday, isFalse);
    expect(summary.nextCheckup, isNull);
  });
}
