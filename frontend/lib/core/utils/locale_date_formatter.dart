/// Format tanggal dan waktu sesuai locale aplikasi.
///
/// Tanggal disimpan sebagai ISO-8601/`YYYY-MM-DD` di database; tampilan
/// mengikuti locale aktif (Tetum, Português, Indonesia). Locale `tet` tidak
/// tersedia di data locale bawaan `intl`, sehingga nama bulan Tetum
/// didefinisikan secara eksplisit di sini.
abstract final class LocaleDateFormatter {
  static const Map<String, List<String>> _monthNames = <String, List<String>>{
    'tet': <String>[
      'Janeiru',
      'Fevreiru',
      'Marsu',
      'Abríl',
      'Maiu',
      'Juñu',
      'Jullu',
      'Agostu',
      'Setembru',
      'Outubru',
      'Novembru',
      'Dezembru',
    ],
    'pt': <String>[
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ],
    'id': <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ],
  };

  static List<String> _monthsFor(String languageCode) {
    return _monthNames[languageCode] ?? _monthNames['tet']!;
  }

  /// Format tanggal lokal, contoh:
  /// - `tet`: `17 Dezembru 2026`
  /// - `pt`: `17 de dezembro de 2026`
  /// - `id`: `17 Desember 2026`
  static String date(DateTime value, String languageCode) {
    final local = value.isUtc ? value.toLocal() : value;
    final months = _monthsFor(languageCode);
    final month = months[local.month - 1];
    final day = local.day;
    final year = local.year.toString().padLeft(4, '0');
    if (languageCode == 'pt') {
      return '$day de $month de $year';
    }
    return '$day $month $year';
  }

  /// Format jam lokal 24 jam (`HH:mm`).
  static String time(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Format tanggal dan waktu lokal sesuai locale.
  static String dateTime(DateTime value, String languageCode) {
    final local = value.toLocal();
    return '${date(local, languageCode)} ${time(local)}';
  }
}
