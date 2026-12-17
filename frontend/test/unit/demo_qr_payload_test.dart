import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/utils/demo_qr_payload.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/models/user.dart';

User _demoUser({
  String id = 'demo-patient-001',
  String fullName = 'Maria da Costa Demo',
  String? allergies = 'Penicillin (demo)',
  String? phone = '+670-000-0000',
}) {
  return User(
    id: id,
    fullName: fullName,
    birthDate: DateTime(1998, 4, 12),
    birthYear: 1998,
    gender: Gender.female,
    bloodType: BloodType.oPositive,
    allergies: allergies,
    municipality: 'Dili (Demo)',
    postu: 'Dom Aleixo (Demo)',
    suco: 'Bairro Pite (Demo)',
    aldeia: 'Aldeia Ficticia 1 (Demo)',
    phone: phone,
    fingerprintToken: 'demo-fingerprint-patient-001',
    role: UserRole.patient,
    medicalLicenseNo: null,
    facilityName: null,
    isDemo: true,
    createdAt: DateTime.utc(2026, 12, 16, 8),
    updatedAt: DateTime.utc(2026, 12, 16, 8),
  );
}

void main() {
  test('payload QR demo deterministik dan berformat identifier opaque', () {
    final user = _demoUser();
    final first = DemoQrPayload.forUser(user);
    final second = DemoQrPayload.forUser(user);

    expect(first, second);
    expect(
      RegExp(r'^istoriamed-demo:[0-9a-f]{16}$').hasMatch(first),
      isTrue,
      reason: first,
    );
  });

  test('payload QR berbeda untuk akun demo yang berbeda', () {
    final patient = DemoQrPayload.forUser(_demoUser());
    final other = DemoQrPayload.forUser(
      _demoUser(id: 'demo-patient-002', fullName: 'Domingos Freitas Demo'),
    );
    expect(patient, isNot(other));
  });

  test('payload QR tidak memuat PII/PHI', () {
    final user = _demoUser();
    final payload = DemoQrPayload.forUser(user);

    final forbiddenValues = <String>[
      user.id,
      user.fullName,
      'Maria',
      'Costa',
      '1998-04-12',
      '12/04/1998',
      '1998',
      user.allergies!,
      'Penicillin',
      user.phone!,
      '+670-000-0000',
      user.bloodType!.dbValue,
      user.municipality!,
      user.postu!,
      user.suco!,
      user.aldeia!,
      user.fingerprintToken!,
    ];
    for (final value in forbiddenValues) {
      expect(
        payload.contains(value),
        isFalse,
        reason: 'Payload QR tidak boleh memuat "$value"',
      );
    }
  });
}
