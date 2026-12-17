import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/utils/date_codec.dart';

void main() {
  group('DateCodec', () {
    test('format dan parse tanggal YYYY-MM-DD round-trip', () {
      final date = DateTime(1998, 4, 12);
      expect(DateCodec.formatDateOnly(date), '1998-04-12');
      expect(DateCodec.parseDateOnly('1998-04-12'), DateTime(1998, 4, 12));
      expect(DateCodec.parseDateOnly(null), isNull);
      expect(DateCodec.formatDateOnly(null), isNull);
    });

    test('menolak format dan tanggal kalender tidak valid', () {
      expect(
        () => DateCodec.parseDateOnly('12-04-1998'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => DateCodec.parseDateOnly('2026-02-30'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => DateCodec.parseDateOnly('2026-13-01'),
        throwsA(isA<FormatException>()),
      );
    });

    test('timestamp dinormalisasi ke UTC ISO-8601', () {
      final parsed = DateCodec.parseTimestamp('2026-12-16T08:30:00.000Z');
      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isTrue);
      expect(DateCodec.formatTimestamp(parsed), '2026-12-16T08:30:00.000Z');

      final withOffset = DateCodec.parseTimestamp('2026-12-16T17:30:00+09:00');
      expect(DateCodec.formatTimestamp(withOffset), '2026-12-16T08:30:00.000Z');
      expect(DateCodec.parseTimestamp(null), isNull);
      expect(DateCodec.formatTimestamp(null), isNull);
      expect(
        () => DateCodec.parseTimestamp('bukan-timestamp'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
