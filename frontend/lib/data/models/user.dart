import '../../core/utils/date_codec.dart';
import 'enums.dart';
import 'mapping_helpers.dart';

/// Model typed untuk baris tabel `users`.
class User {
  User({
    required this.id,
    required this.fullName,
    this.birthDate,
    this.birthYear,
    this.gender,
    this.bloodType,
    this.allergies,
    this.municipality,
    this.postu,
    this.suco,
    this.aldeia,
    this.phone,
    this.fingerprintToken,
    required this.role,
    this.medicalLicenseNo,
    this.facilityName,
    required this.isDemo,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  }) {
    if (birthYear != null && (birthYear! < 1900 || birthYear! > 2200)) {
      throw ArgumentError.value(
        birthYear,
        'birthYear',
        'Harus di antara 1900 dan 2200',
      );
    }
  }

  final String id;
  final String fullName;
  final DateTime? birthDate;
  final int? birthYear;
  final Gender? gender;
  final BloodType? bloodType;
  final String? allergies;
  final String? municipality;
  final String? postu;
  final String? suco;
  final String? aldeia;
  final String? phone;
  final String? fingerprintToken;
  final UserRole role;
  final String? medicalLicenseNo;
  final String? facilityName;
  final bool isDemo;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  bool get isMedicalStaff => role.isMedicalStaff;

  factory User.fromMap(Map<String, Object?> row) {
    return User(
      id: requireString(row, 'id'),
      fullName: requireString(row, 'full_name'),
      birthDate: DateCodec.parseDateOnly(optionalString(row, 'birth_date')),
      birthYear: optionalInt(row, 'birth_year'),
      gender: Gender.parseNullable(optionalString(row, 'gender')),
      bloodType: BloodType.parseNullable(optionalString(row, 'blood_type')),
      allergies: optionalString(row, 'allergies'),
      municipality: optionalString(row, 'municipality'),
      postu: optionalString(row, 'postu'),
      suco: optionalString(row, 'suco'),
      aldeia: optionalString(row, 'aldeia'),
      phone: optionalString(row, 'phone'),
      fingerprintToken: optionalString(row, 'fingerprint_token'),
      role: UserRole.parse(requireString(row, 'role')),
      medicalLicenseNo: optionalString(row, 'medical_license_no'),
      facilityName: optionalString(row, 'facility_name'),
      isDemo: requireBoolFromInt(row, 'is_demo'),
      createdAt: DateCodec.parseTimestamp(requireString(row, 'created_at'))!,
      updatedAt: DateCodec.parseTimestamp(requireString(row, 'updated_at'))!,
      syncStatus: SyncStatus.parse(optionalString(row, 'sync_status')),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'full_name': fullName,
      'birth_date': DateCodec.formatDateOnly(birthDate),
      'birth_year': birthYear,
      'gender': gender?.dbValue,
      'blood_type': bloodType?.dbValue,
      'allergies': allergies,
      'municipality': municipality,
      'postu': postu,
      'suco': suco,
      'aldeia': aldeia,
      'phone': phone,
      'fingerprint_token': fingerprintToken,
      'role': role.dbValue,
      'medical_license_no': medicalLicenseNo,
      'facility_name': facilityName,
      'is_demo': isDemo ? 1 : 0,
      'created_at': DateCodec.formatTimestamp(createdAt),
      'updated_at': DateCodec.formatTimestamp(updatedAt),
    };
  }
}
