import 'package:istoriamed_tl/core/biometric/biometric_service.dart';

/// Fake [BiometricService] untuk test tanpa memanggil plugin `local_auth`.
class FakeBiometricService implements BiometricService {
  FakeBiometricService(this.result);

  final BiometricAuthResult result;
  int callCount = 0;
  String? lastReason;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    callCount++;
    lastReason = reason;
    return result;
  }
}
