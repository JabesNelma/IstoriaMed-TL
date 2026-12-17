/// Label tampilan Beranda dalam Bahasa Indonesia (sebelum i18n v0.0.17).
abstract final class HomeLabels {
  static const String unknown = 'Tidak diketahui';
  static const String notRecorded = 'Tidak dicatat';

  static String date(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final year = value.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  static String time(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String bloodType(String? dbValue) {
    final value = dbValue?.trim();
    if (value == null || value.isEmpty) {
      return unknown;
    }
    return value;
  }
}
