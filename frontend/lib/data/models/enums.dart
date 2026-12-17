/// Enum domain yang dipetakan ke nilai CHECK pada schema SQLite.
library;

/// Role pengguna sesuai `users.role`.
enum UserRole {
  patient('patient'),
  doctor('doctor'),
  nurse('nurse'),
  midwife('midwife'),
  admin('admin');

  const UserRole(this.dbValue);

  final String dbValue;

  /// Tenaga medis yang boleh melakukan pemeriksaan pasien lain.
  bool get isMedicalStaff =>
      this == UserRole.doctor ||
      this == UserRole.nurse ||
      this == UserRole.midwife;

  /// Admin rumah sakit: operasional non-klinis.
  bool get isAdmin => this == UserRole.admin;

  static UserRole? tryParse(String? value) {
    for (final role in UserRole.values) {
      if (role.dbValue == value) {
        return role;
      }
    }
    return null;
  }

  static UserRole parse(String? value) {
    final role = tryParse(value);
    if (role == null) {
      throw FormatException('Role pengguna tidak valid: $value');
    }
    return role;
  }
}

/// Gender opsional sesuai `users.gender`.
enum Gender {
  male('male'),
  female('female'),
  other('other'),
  unknown('unknown');

  const Gender(this.dbValue);

  final String dbValue;

  static Gender? tryParse(String? value) {
    if (value == null) {
      return null;
    }
    for (final gender in Gender.values) {
      if (gender.dbValue == value) {
        return gender;
      }
    }
    return null;
  }

  static Gender? parseNullable(String? value) {
    if (value == null) {
      return null;
    }
    final gender = tryParse(value);
    if (gender == null) {
      throw FormatException('Gender tidak valid: $value');
    }
    return gender;
  }
}

/// Golongan darah opsional sesuai `users.blood_type`.
enum BloodType {
  aPositive('A+'),
  aNegative('A-'),
  bPositive('B+'),
  bNegative('B-'),
  abPositive('AB+'),
  abNegative('AB-'),
  oPositive('O+'),
  oNegative('O-');

  const BloodType(this.dbValue);

  final String dbValue;

  static BloodType? tryParse(String? value) {
    if (value == null) {
      return null;
    }
    for (final type in BloodType.values) {
      if (type.dbValue == value) {
        return type;
      }
    }
    return null;
  }

  static BloodType? parseNullable(String? value) {
    if (value == null) {
      return null;
    }
    final type = tryParse(value);
    if (type == null) {
      throw FormatException('Golongan darah tidak valid: $value');
    }
    return type;
  }
}

/// Tipe notifikasi sesuai `notifications.type`.
enum NotificationType {
  medication('medication'),
  checkup('checkup');

  const NotificationType(this.dbValue);

  final String dbValue;

  static NotificationType parse(String? value) {
    for (final type in NotificationType.values) {
      if (type.dbValue == value) {
        return type;
      }
    }
    throw FormatException('Tipe notifikasi tidak valid: $value');
  }
}

/// Status sinkronisasi baris lokal.
enum SyncStatus {
  pending('pending'),
  synced('synced'),
  failed('failed');

  const SyncStatus(this.dbValue);

  final String dbValue;

  static SyncStatus parse(String? value) {
    for (final status in SyncStatus.values) {
      if (status.dbValue == value) {
        return status;
      }
    }
    return SyncStatus.synced;
  }
}
