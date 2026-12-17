/// Konstanta pembentukan jadwal pengingat lokal fase 1.
///
/// Jadwal reminder dibuat terbatas agar tabel `notifications` tidak tumbuh
/// tanpa batas saat resep berdurasi panjang.
abstract final class ReminderConstants {
  /// Horizon maksimum pembuatan reminder obat (dalam hari) mulai hari ini.
  ///
  /// Reminder hanya dibuat untuk tanggal dalam rentang
  /// `[today, today + horizonDays)` yang juga berada di dalam rentang aktif
  /// resep (`start_date` sampai `duration_days`).
  static const int horizonDays = 7;

  /// Jam lokal default untuk reminder kontrol ulang.
  static const int checkupReminderHour = 9;
}
