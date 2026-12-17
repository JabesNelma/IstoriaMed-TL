import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'biometric_service.dart';

/// Implementasi [BiometricService] yang memanggil prompt biometrik native
/// perangkat melalui plugin `local_auth`.
///
/// Hanya meminta verifikasi biometrik (`biometricOnly: true`) dan tidak
/// menyimpan citra/template biometrik. Jika perangkat tidak mendukung atau
/// gagal, hasil dikembalikan sebagai status yang dapat ditangani UI.
class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService({LocalAuthentication? localAuthentication})
    : _localAuthentication = localAuthentication ?? LocalAuthentication();

  final LocalAuthentication _localAuthentication;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    try {
      final deviceSupported = await _localAuthentication.isDeviceSupported();
      if (!deviceSupported) {
        return BiometricAuthResult.unavailable;
      }

      final canCheckBiometrics = await _localAuthentication.canCheckBiometrics;
      if (!canCheckBiometrics) {
        return BiometricAuthResult.unavailable;
      }

      final availableBiometrics = await _localAuthentication
          .getAvailableBiometrics();
      if (availableBiometrics.isEmpty) {
        return BiometricAuthResult.notEnrolled;
      }

      final didAuthenticate = await _localAuthentication.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return didAuthenticate
          ? BiometricAuthResult.authenticated
          : BiometricAuthResult.cancelled;
    } on LocalAuthException catch (error) {
      return _mapException(error);
    } on PlatformException catch (error) {
      return _mapPlatformException(error.code);
    } on MissingPluginException {
      return BiometricAuthResult.unavailable;
    } on UnsupportedError {
      return BiometricAuthResult.unavailable;
    } catch (_) {
      return BiometricAuthResult.error;
    }
  }

  BiometricAuthResult _mapException(LocalAuthException error) {
    return switch (error.code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled ||
      LocalAuthExceptionCode.timeout => BiometricAuthResult.cancelled,
      LocalAuthExceptionCode.noCredentialsSet ||
      LocalAuthExceptionCode.noBiometricsEnrolled =>
        BiometricAuthResult.notEnrolled,
      LocalAuthExceptionCode.temporaryLockout ||
      LocalAuthExceptionCode.biometricLockout => BiometricAuthResult.lockedOut,
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
      LocalAuthExceptionCode.uiUnavailable ||
      LocalAuthExceptionCode.authInProgress => BiometricAuthResult.unavailable,
      LocalAuthExceptionCode.deviceError ||
      LocalAuthExceptionCode.unknownError ||
      LocalAuthExceptionCode.userRequestedFallback => BiometricAuthResult.error,
    };
  }

  BiometricAuthResult _mapPlatformException(String? code) {
    return switch (code) {
      'NotAvailable' ||
      'NotSupported' ||
      'PasscodeNotSet' => BiometricAuthResult.unavailable,
      'NotEnrolled' => BiometricAuthResult.notEnrolled,
      'LockedOut' || 'PermanentlyLockedOut' => BiometricAuthResult.lockedOut,
      _ => BiometricAuthResult.error,
    };
  }
}
