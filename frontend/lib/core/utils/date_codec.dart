/// Utilitas konversi tanggal dan timestamp antara model Dart dan SQLite.
///
/// Mengikuti konvensi `docs/SCHEMA.md`:
/// - tanggal disimpan sebagai `YYYY-MM-DD`;
/// - timestamp disimpan sebagai ISO-8601 UTC, contoh
///   `2026-12-16T08:30:00.000Z`.
abstract final class DateCodec {
  static final RegExp _dateOnlyPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Mengubah teks `YYYY-MM-DD` menjadi [DateTime] lokal tengah malam.
  ///
  /// Mengembalikan `null` bila [value] `null`. Melempar [FormatException] bila
  /// format atau tanggal kalender tidak valid.
  static DateTime? parseDateOnly(String? value) {
    if (value == null) {
      return null;
    }
    final match = _dateOnlyPattern.firstMatch(value);
    if (match == null) {
      throw FormatException('Tanggal harus berformat YYYY-MM-DD: $value');
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      throw FormatException('Tanggal kalender tidak valid: $value');
    }
    return date;
  }

  /// Mengubah [DateTime] menjadi teks `YYYY-MM-DD`.
  static String? formatDateOnly(DateTime? value) {
    if (value == null) {
      return null;
    }
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Mengubah ISO-8601 menjadi [DateTime] UTC.
  static DateTime? parseTimestamp(String? value) {
    if (value == null) {
      return null;
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('Timestamp ISO-8601 tidak valid: $value');
    }
    return parsed.toUtc();
  }

  /// Mengubah [DateTime] menjadi ISO-8601 UTC dengan akhiran `Z`.
  static String? formatTimestamp(DateTime? value) {
    return value?.toUtc().toIso8601String();
  }
}
