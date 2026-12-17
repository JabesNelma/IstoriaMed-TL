import '../../data/models/user.dart';

/// Pembuat payload QR identitas demo yang aman.
///
/// Payload hanya memuat identifier demo opaque yang diturunkan dari ID internal
/// akun demo. Nama lengkap, tanggal lahir, alergi, diagnosis, nomor telepon,
/// dan data kesehatan lain tidak pernah dimasukkan ke payload.
abstract final class DemoQrPayload {
  static const String prefix = 'istoriamed-demo';

  /// Mengembalikan payload QR deterministik untuk [user].
  static String forUser(User user) {
    final hash = _fnv1a64('${user.id}|$prefix-v1');
    final hex = hash.toRadixString(16).padLeft(16, '0');
    return '$prefix:$hex';
  }

  /// Hash FNV-1a 64-bit cukup untuk identifier demo non-kriptografis.
  static int _fnv1a64(String input) {
    var hash = 0xcbf29ce484222325;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x100000001b3) & 0xffffffffffffffff;
    }
    return hash;
  }
}
