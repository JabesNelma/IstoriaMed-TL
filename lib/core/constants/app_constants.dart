/// Konstanta global aplikasi IstoriaMed-TL fase 1.
abstract final class AppConstants {
  static const String appName = 'IstoriaMed-TL';
  static const String databaseName = 'istoriamed_tl.db';
  static const String demoLabel = 'DEMO';

  /// Akun default pada instalasi baru adalah akun admin demo karena data
  /// pasien mulai kosong dan diinput lewat halaman admin.
  static const String defaultActiveUserId = 'demo-admin-001';
}
