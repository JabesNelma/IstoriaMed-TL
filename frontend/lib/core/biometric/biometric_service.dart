/// Status hasil verifikasi biometrik perangkat.
enum BiometricAuthStatus {
  /// Pengguna berhasil memverifikasi sidik jari/biometrik.
  authenticated,

  /// Verifikasi gagal (mis. sidik jari tidak cocok).
  failed,

  /// Verifikasi dibatalkan oleh pengguna atau sistem.
  cancelled,

  /// Perangkat tidak mendukung biometrik/plugin tidak tersedia.
  unavailable,

  /// Perangkat mendukung biometrik tetapi belum ada sidik jari terdaftar.
  notEnrolled,

  /// Biometrik terkunci sementara/permanen karena terlalu banyak percobaan.
  lockedOut,

  /// Terjadi kesalahan lain saat verifikasi.
  error,
}

/// Hasil verifikasi biometrik yang aman ditampilkan di UI.
///
/// Tidak menyimpan citra, template, atau data biometrik mentah apa pun.
class BiometricAuthResult {
  const BiometricAuthResult(this.status, {this.message});

  final BiometricAuthStatus status;
  final String? message;

  bool get isAuthenticated => status == BiometricAuthStatus.authenticated;

  static const BiometricAuthResult authenticated = BiometricAuthResult(
    BiometricAuthStatus.authenticated,
  );
  static const BiometricAuthResult failed = BiometricAuthResult(
    BiometricAuthStatus.failed,
  );
  static const BiometricAuthResult cancelled = BiometricAuthResult(
    BiometricAuthStatus.cancelled,
  );
  static const BiometricAuthResult unavailable = BiometricAuthResult(
    BiometricAuthStatus.unavailable,
  );
  static const BiometricAuthResult notEnrolled = BiometricAuthResult(
    BiometricAuthStatus.notEnrolled,
  );
  static const BiometricAuthResult lockedOut = BiometricAuthResult(
    BiometricAuthStatus.lockedOut,
  );
  static const BiometricAuthResult error = BiometricAuthResult(
    BiometricAuthStatus.error,
  );

  @override
  String toString() => 'BiometricAuthResult(${status.name})';
}

/// Abstraksi verifikasi biometrik agar mudah di-mock pada unit/widget test.
///
/// Implementasi nyata memanggil prompt sidik jari sistem operasi melalui
/// `local_auth`. Implementasi tidak boleh menyimpan data biometrik mentah.
abstract interface class BiometricService {
  Future<BiometricAuthResult> authenticate({required String reason});
}
