import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/user.dart';
import '../../data/repositories/user_repository.dart';

/// Pemetaan mock sidik jari ke pasien demo.
///
/// Fase 1 tidak memindai atau menyimpan biometrik mentah. Simulasi hanya
/// mencocokkan token dummy yang sudah tersimpan pada kolom
/// `users.fingerprint_token` milik pasien demo yang dipetakan eksplisit.
class MockBiometricIdentifier {
  const MockBiometricIdentifier({this.demoToken = defaultDemoToken});

  /// Token dummy yang dipetakan ke pasien demo fixture (`demo-patient-001`).
  /// Seeder produksi v0.2.0 tidak lagi membuat pasien fiktif.
  static const String defaultDemoToken = 'demo-fingerprint-patient-001';

  final String demoToken;

  Future<User?> identifyMappedDemoPatient(AppDatabase database) async {
    final user = await UserRepository(
      database,
    ).findByFingerprintToken(demoToken);
    if (user == null || user.role != UserRole.patient || !user.isDemo) {
      return null;
    }
    return user;
  }
}
