import '../../app/localization/l10n.dart';
import 'biometric_service.dart';

/// Pesan error biometrik yang ramah pengguna sesuai locale aktif.
abstract final class BiometricLabels {
  static String message(AppLocalizations l10n, BiometricAuthStatus status) {
    return switch (status) {
      BiometricAuthStatus.authenticated => '',
      BiometricAuthStatus.failed => l10n.biometricAuthFailed,
      BiometricAuthStatus.cancelled => l10n.biometricAuthCancelled,
      BiometricAuthStatus.unavailable => l10n.biometricAuthUnavailable,
      BiometricAuthStatus.notEnrolled => l10n.biometricAuthNotEnrolled,
      BiometricAuthStatus.lockedOut => l10n.biometricAuthLockedOut,
      BiometricAuthStatus.error => l10n.biometricAuthError,
    };
  }
}
