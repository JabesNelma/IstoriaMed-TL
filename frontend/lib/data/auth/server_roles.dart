import '../models/enums.dart';

/// Role pada backend NestJS.
enum ServerRole {
  patient('PATIENT'),
  doctor('DOCTOR'),
  nurse('NURSE'),
  midwife('MIDWIFE'),
  hospitalAdmin('HOSPITAL_ADMIN'),
  superAdmin('SUPER_ADMIN');

  const ServerRole(this.value);

  final String value;

  static ServerRole? tryParse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toUpperCase();
    for (final role in ServerRole.values) {
      if (role.value == normalized) return role;
    }
    return null;
  }

  UserRole get localRole {
    return switch (this) {
      ServerRole.patient => UserRole.patient,
      ServerRole.doctor => UserRole.doctor,
      ServerRole.nurse => UserRole.nurse,
      ServerRole.midwife => UserRole.midwife,
      ServerRole.hospitalAdmin => UserRole.admin,
      ServerRole.superAdmin => UserRole.admin,
    };
  }

  static UserRole toLocal(String? raw) {
    return tryParse(raw)?.localRole ?? UserRole.patient;
  }
}
