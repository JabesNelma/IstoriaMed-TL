/// Konfigurasi build aplikasi.
///
/// Nilai produksi dapat di-override lewat `--dart-define`:
/// - `API_BASE_URL=http://192.168.1.10:3000` untuk HP fisik di jaringan LAN
///   (default emulator Android `http://10.0.2.2:3000`).
/// - `DEMO_MODE=true` untuk build demo/test yang memakai role picker lokal.
abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const bool demoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: false,
  );
}
