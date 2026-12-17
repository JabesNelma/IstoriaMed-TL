import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/policy/role_policy.dart';
import 'package:istoriamed_tl/data/models/enums.dart';

void main() {
  group('RolePolicy matriks role', () {
    test('semua role memiliki capability pasien sendiri', () {
      for (final role in UserRole.values) {
        expect(RolePolicy.can(role, AppCapability.viewOwnProfile), isTrue);
        expect(
          RolePolicy.can(role, AppCapability.viewOwnMedicalHistory),
          isTrue,
        );
        expect(
          RolePolicy.can(role, AppCapability.viewOwnNotifications),
          isTrue,
        );
        expect(RolePolicy.can(role, AppCapability.viewOwnDemoQr), isTrue);
        expect(RolePolicy.can(role, AppCapability.useDemoRoleSwitcher), isTrue);
      }
    });

    test('pasien tidak memiliki capability pemeriksaan pasien lain', () {
      const patientOnly = <AppCapability>{
        AppCapability.viewOwnProfile,
        AppCapability.viewOwnMedicalHistory,
        AppCapability.viewOwnNotifications,
        AppCapability.viewOwnDemoQr,
        AppCapability.useDemoRoleSwitcher,
      };
      expect(
        RolePolicy.capabilitiesFor(UserRole.patient),
        containsAll(patientOnly),
      );
      expect(
        RolePolicy.capabilitiesFor(UserRole.patient).difference(patientOnly),
        isEmpty,
      );
      for (final capability in <AppCapability>[
        AppCapability.searchPatients,
        AppCapability.registerPatient,
        AppCapability.viewPatientHistory,
        AppCapability.createExamination,
        AppCapability.editSoapSubjective,
        AppCapability.editSoapObjective,
        AppCapability.editSoapAssessment,
        AppCapability.editSoapPlan,
        AppCapability.prescribeMedication,
        AppCapability.setNextCheckupDate,
      ]) {
        expect(RolePolicy.can(UserRole.patient, capability), isFalse);
      }
      expect(RolePolicy.canAccessOtherPatients(UserRole.patient), isFalse);
    });

    test('dokter memiliki SOAP lengkap, resep, dan pencarian pasien', () {
      for (final capability in <AppCapability>[
        AppCapability.searchPatients,
        AppCapability.viewPatientHistory,
        AppCapability.createExamination,
        AppCapability.editSoapSubjective,
        AppCapability.editSoapObjective,
        AppCapability.editSoapAssessment,
        AppCapability.editSoapPlan,
        AppCapability.prescribeMedication,
        AppCapability.setNextCheckupDate,
      ]) {
        expect(RolePolicy.can(UserRole.doctor, capability), isTrue);
      }
      expect(
        RolePolicy.can(UserRole.doctor, AppCapability.registerPatient),
        isFalse,
      );
      expect(RolePolicy.canAccessOtherPatients(UserRole.doctor), isTrue);
    });

    test('perawat dan bidan hanya mengisi S/O dan tidak boleh A/P/resep', () {
      for (final role in <UserRole>[UserRole.nurse, UserRole.midwife]) {
        for (final capability in <AppCapability>[
          AppCapability.searchPatients,
          AppCapability.viewPatientHistory,
          AppCapability.createExamination,
          AppCapability.editSoapSubjective,
          AppCapability.editSoapObjective,
        ]) {
          expect(RolePolicy.can(role, capability), isTrue);
        }
        expect(RolePolicy.can(role, AppCapability.registerPatient), isFalse);
        for (final capability in <AppCapability>[
          AppCapability.editSoapAssessment,
          AppCapability.editSoapPlan,
          AppCapability.prescribeMedication,
          AppCapability.setNextCheckupDate,
        ]) {
          expect(RolePolicy.can(role, capability), isFalse);
        }
        expect(RolePolicy.canAccessOtherPatients(role), isTrue);
      }
    });

    test('admin rumah sakit memiliki capability operasional non-klinis', () {
      for (final capability in <AppCapability>[
        AppCapability.viewOwnProfile,
        AppCapability.viewOwnMedicalHistory,
        AppCapability.viewOwnNotifications,
        AppCapability.viewOwnDemoQr,
        AppCapability.useDemoRoleSwitcher,
        AppCapability.registerPatient,
        AppCapability.manageMedicineStock,
        AppCapability.manageDoctorSchedules,
        AppCapability.viewTodayConsultations,
      ]) {
        expect(RolePolicy.can(UserRole.admin, capability), isTrue);
      }
      for (final capability in <AppCapability>[
        AppCapability.searchPatients,
        AppCapability.viewPatientHistory,
        AppCapability.createExamination,
        AppCapability.editSoapSubjective,
        AppCapability.editSoapObjective,
        AppCapability.editSoapAssessment,
        AppCapability.editSoapPlan,
        AppCapability.prescribeMedication,
        AppCapability.setNextCheckupDate,
        AppCapability.editAuditMetadata,
        AppCapability.deleteMedicalRecord,
      ]) {
        expect(RolePolicy.can(UserRole.admin, capability), isFalse);
      }
      expect(RolePolicy.canAccessOtherPatients(UserRole.admin), isFalse);
      expect(
        RolePolicy.canAccessPatientData(
          UserRole.admin,
          activeUserId: 'admin-1',
          targetPatientId: 'patient-1',
        ),
        isFalse,
      );
    });

    test('pasien tidak memiliki capability operasional admin/staf', () {
      for (final capability in <AppCapability>[
        AppCapability.manageMedicineStock,
        AppCapability.manageDoctorSchedules,
        AppCapability.viewTodayConsultations,
      ]) {
        expect(RolePolicy.can(UserRole.patient, capability), isFalse);
      }
    });

    test('metadata audit dan hapus pemeriksaan ditolak untuk semua role', () {
      for (final role in UserRole.values) {
        expect(RolePolicy.can(role, AppCapability.editAuditMetadata), isFalse);
        expect(
          RolePolicy.can(role, AppCapability.deleteMedicalRecord),
          isFalse,
        );
      }
    });

    test('akses data pasien dibatasi untuk pasien sendiri', () {
      expect(
        RolePolicy.canAccessPatientData(
          UserRole.patient,
          activeUserId: 'patient-1',
          targetPatientId: 'patient-1',
        ),
        isTrue,
      );
      expect(
        RolePolicy.canAccessPatientData(
          UserRole.patient,
          activeUserId: 'patient-1',
          targetPatientId: 'patient-2',
        ),
        isFalse,
      );
      for (final role in <UserRole>[
        UserRole.doctor,
        UserRole.nurse,
        UserRole.midwife,
      ]) {
        expect(
          RolePolicy.canAccessPatientData(
            role,
            activeUserId: 'staff-1',
            targetPatientId: 'patient-2',
          ),
          isTrue,
        );
      }
    });
  });
}
