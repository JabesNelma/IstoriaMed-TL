import '../../data/models/enums.dart';

/// Kemampuan aplikasi yang dikendalikan oleh role terpusat.
///
/// Widget dan repository harus memeriksa capability melalui [RolePolicy],
/// bukan menulis kondisi role tersebar di banyak tempat.
enum AppCapability {
  viewOwnProfile,
  viewOwnMedicalHistory,
  viewOwnNotifications,
  viewOwnDemoQr,
  useDemoRoleSwitcher,
  searchPatients,
  registerPatient,
  viewPatientHistory,
  createExamination,
  editSoapSubjective,
  editSoapObjective,
  editSoapAssessment,
  editSoapPlan,
  prescribeMedication,
  setNextCheckupDate,
  editAuditMetadata,
  deleteMedicalRecord,
  manageMedicineStock,
  manageDoctorSchedules,
  viewTodayConsultations,
}

/// Policy akses berbasis role fase 1.
///
/// Matriks mengikuti `docs/PRD.md` bagian 3.2:
/// - Semua role memiliki fitur pasien miliknya sendiri.
/// - Tenaga medis dapat mencari pasien yang sudah ada dan membuat pemeriksaan;
///   pendaftaran pasien baru hanya untuk admin rumah sakit.
/// - Dokter dapat mengisi seluruh SOAP dan meresepkan.
/// - Perawat dan bidan hanya dapat mengisi S/O; A/P dan resep tidak diizinkan.
/// - Admin rumah sakit dapat mendaftarkan pasien dan mengelola operasional
///   (stok obat, jadwal dokter, konsultasi hari ini read-only), tetapi tidak
///   menulis SOAP/rekam medis dan tidak mengakses pemeriksaan sebagai tenaga
///   medis.
/// - Tidak ada role yang boleh mengubah metadata audit atau menghapus
///   pemeriksaan.
abstract final class RolePolicy {
  static const Set<AppCapability> _ownCapabilities = <AppCapability>{
    AppCapability.viewOwnProfile,
    AppCapability.viewOwnMedicalHistory,
    AppCapability.viewOwnNotifications,
    AppCapability.viewOwnDemoQr,
    AppCapability.useDemoRoleSwitcher,
  };

  static const Set<AppCapability> _medicalSharedCapabilities = <AppCapability>{
    ..._ownCapabilities,
    AppCapability.searchPatients,
    AppCapability.viewPatientHistory,
    AppCapability.createExamination,
    AppCapability.editSoapSubjective,
    AppCapability.editSoapObjective,
  };

  static const Map<UserRole, Set<AppCapability>> _matrix =
      <UserRole, Set<AppCapability>>{
        UserRole.patient: _ownCapabilities,
        UserRole.doctor: <AppCapability>{
          ..._medicalSharedCapabilities,
          AppCapability.editSoapAssessment,
          AppCapability.editSoapPlan,
          AppCapability.prescribeMedication,
          AppCapability.setNextCheckupDate,
        },
        UserRole.nurse: _medicalSharedCapabilities,
        UserRole.midwife: _medicalSharedCapabilities,
        UserRole.admin: <AppCapability>{
          ..._ownCapabilities,
          AppCapability.registerPatient,
          AppCapability.manageMedicineStock,
          AppCapability.manageDoctorSchedules,
          AppCapability.viewTodayConsultations,
        },
      };

  /// Seluruh capability yang dimiliki [role] dalam bentuk read-only.
  static Set<AppCapability> capabilitiesFor(UserRole role) {
    return Set<AppCapability>.unmodifiable(
      _matrix[role] ?? const <AppCapability>{},
    );
  }

  /// Mengembalikan `true` bila [role] memiliki [capability].
  static bool can(UserRole role, AppCapability capability) {
    return (_matrix[role] ?? const <AppCapability>{}).contains(capability);
  }

  /// Role tenaga medis yang boleh mengakses data pasien lain.
  static bool canAccessOtherPatients(UserRole role) {
    return can(role, AppCapability.searchPatients) &&
        can(role, AppCapability.viewPatientHistory);
  }

  /// Mengakses data pasien tertentu: pasien hanya untuk dirinya sendiri,
  /// tenaga medis hanya bila memiliki capability riwayat pasien.
  static bool canAccessPatientData(
    UserRole role, {
    required String activeUserId,
    required String targetPatientId,
  }) {
    if (role == UserRole.patient) {
      return activeUserId == targetPatientId;
    }
    return can(role, AppCapability.viewPatientHistory);
  }
}
