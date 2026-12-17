import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeApiUser {
  FakeApiUser({
    required this.id,
    required this.email,
    required this.username,
    required this.password,
    required this.fullName,
    required this.role,
    this.facilityId,
    this.facilityName,
    this.patientId,
  });

  final String id;
  final String email;
  final String username;
  final String password;
  final String fullName;
  final String role;
  final String? facilityId;
  final String? facilityName;
  String? patientId;
  String? birthDate;
  String? gender;
  String? bloodType;
  String? allergies;
  String? municipality;
  String? postu;
  String? suco;
  String? aldeia;
  String? phone;
}

/// Backend palsu untuk test auth/stats/sync Flutter.
class FakeApiBackend {
  FakeApiBackend() {
    users.add(
      FakeApiUser(
        id: 'user-admin-1',
        email: 'admin@example.com',
        username: 'admin',
        password: 'AdminPass123',
        fullName: 'Admin Rumah Sakit',
        role: 'HOSPITAL_ADMIN',
        facilityId: 'fac-1',
        facilityName: 'HNGV Dili',
      ),
    );
    users.add(
      FakeApiUser(
        id: 'user-doctor-1',
        email: 'doctor@example.com',
        username: 'doctor',
        password: 'DoctorPass123',
        fullName: 'Dr. Fake',
        role: 'DOCTOR',
        facilityId: 'fac-1',
        facilityName: 'HNGV Dili',
      ),
    );
    users.add(
      FakeApiUser(
        id: 'user-super-1',
        email: 'super@example.com',
        username: 'super',
        password: 'SuperPass123',
        fullName: 'Super Admin',
        role: 'SUPER_ADMIN',
      ),
    );
  }

  final List<FakeApiUser> users = <FakeApiUser>[];
  final Map<String, String> accessTokens = <String, String>{};
  final Map<String, String> refreshTokens = <String, String>{};
  final List<Map<String, dynamic>> registerRequests = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> pushRequests = <Map<String, dynamic>>[];
  final Map<String, List<Map<String, Object?>>> syncedResources = {
    'patients': [],
    'users': [],
    'medical_records': [],
    'prescriptions': [],
    'notifications': [],
    'medicine_stocks': [],
    'doctor_schedules': [],
  };
  int totalPatients = 3;
  bool offline = false;
  int _tokenCounter = 0;

  MockClient get client => MockClient((request) async {
    if (offline) {
      throw const SocketException('offline');
    }
    final path = request.url.path;
    final method = request.method;
    if (method == 'POST' && path == '/auth/register') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      registerRequests.add(body);
      final email = (body['email'] as String).toLowerCase();
      final username = (body['username'] as String).toLowerCase();
      if (users.any((u) => u.email == email || u.username == username)) {
        return http.Response(
          jsonEncode({'message': 'Email or username is already registered'}),
          409,
        );
      }
      final id = 'user-${users.length + 1}';
      final patientId = 'patient-${users.length + 1}';
      final user =
          FakeApiUser(
              id: id,
              email: email,
              username: username,
              password: body['password'] as String,
              fullName: body['fullName'] as String,
              role: 'PATIENT',
              patientId: patientId,
            )
            ..birthDate = body['birthDate'] as String?
            ..gender = body['gender'] as String?
            ..bloodType = body['bloodType'] as String?
            ..allergies = body['allergies'] as String?
            ..municipality = body['municipality'] as String?
            ..postu = body['postu'] as String?
            ..suco = body['suco'] as String?
            ..aldeia = body['aldeia'] as String?
            ..phone = body['phone'] as String?;
      users.add(user);
      return http.Response(jsonEncode(_authResponse(user)), 201);
    }
    if (method == 'POST' && path == '/auth/login') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final identifier = (body['identifier'] as String).toLowerCase();
      final password = body['password'] as String;
      final user = users
          .where((u) => u.email == identifier || u.username == identifier)
          .firstOrNull;
      if (user == null || user.password != password) {
        return http.Response(
          jsonEncode({'message': 'Invalid credentials'}),
          401,
        );
      }
      return http.Response(jsonEncode(_authResponse(user)), 200);
    }
    if (method == 'POST' && path == '/auth/refresh') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final userId = refreshTokens[body['refreshToken']];
      if (userId == null) {
        return http.Response(
          jsonEncode({'message': 'Invalid refresh token'}),
          401,
        );
      }
      final user = users.firstWhere((u) => u.id == userId);
      return http.Response(jsonEncode(_authResponse(user)), 200);
    }
    if (method == 'POST' && path == '/auth/logout') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      refreshTokens.remove(body['refreshToken']);
      return http.Response(jsonEncode({'success': true}), 200);
    }
    final user = _authenticatedUser(request);
    if (user == null && path != '/auth/me') {
      return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
    }
    if (method == 'GET' && path == '/auth/me') {
      if (user == null) {
        return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
      }
      return http.Response(jsonEncode(_meResponse(user)), 200);
    }
    if (method == 'GET' && path == '/patients/stats') {
      if (user == null) {
        return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
      }
      return http.Response(
        jsonEncode({
          'totalPatients': totalPatients,
          'facilityId': user.facilityId,
        }),
        200,
      );
    }
    if (method == 'POST' && path == '/sync/push') {
      if (user == null) {
        return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      pushRequests.add(body);
      final changes = (body['changes'] as List).cast<Map<String, dynamic>>();
      final results = <Map<String, Object?>>[];
      for (final change in changes) {
        final resource = change['resource'] as String;
        final clientId = change['clientId'] as String;
        final bucket = syncedResources[resource]!;
        final existing = bucket.indexWhere(
          (row) => row['clientId'] == clientId,
        );
        if (existing >= 0) {
          results.add({
            'resource': resource,
            'clientId': clientId,
            'status': 'skipped',
            'serverId': bucket[existing]['id'],
            'syncVersion': 1,
          });
        } else {
          final id = 'srv-$resource-${bucket.length + 1}';
          bucket.add({
            'id': id,
            'clientId': clientId,
            if (change['data'] is Map)
              ...(change['data'] as Map).cast<String, Object?>(),
            'updatedAt': DateTime.utc(2026, 12, 17, 9).toIso8601String(),
            'createdAt': DateTime.utc(2026, 12, 17, 9).toIso8601String(),
            'syncVersion': 1,
            'deletedAt': null,
          });
          results.add({
            'resource': resource,
            'clientId': clientId,
            'status': 'created',
            'serverId': id,
            'syncVersion': 1,
          });
        }
      }
      return http.Response(
        jsonEncode({
          'serverTime': DateTime.utc(2026, 12, 17, 9).toIso8601String(),
          'results': results,
        }),
        200,
      );
    }
    if (method == 'POST' && path == '/sync/pull') {
      if (user == null) {
        return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
      }
      return http.Response(
        jsonEncode({
          'serverTime': DateTime.utc(2026, 12, 17, 9).toIso8601String(),
          'changes': syncedResources,
        }),
        200,
      );
    }
    return http.Response(jsonEncode({'message': 'Not found'}), 404);
  });

  FakeApiUser? _authenticatedUser(http.Request request) {
    final header = request.headers['Authorization'];
    if (header == null || !header.startsWith('Bearer ')) return null;
    final token = header.substring('Bearer '.length);
    final userId = accessTokens[token];
    if (userId == null) return null;
    return users.where((u) => u.id == userId).firstOrNull;
  }

  Map<String, Object?> _authResponse(FakeApiUser user) {
    final access = 'access-${++_tokenCounter}';
    final refresh = 'refresh-${++_tokenCounter}';
    accessTokens[access] = user.id;
    refreshTokens[refresh] = user.id;
    return {
      'accessToken': access,
      'refreshToken': refresh,
      'tokenType': 'Bearer',
      'user': {
        'id': user.id,
        'email': user.email,
        'username': user.username,
        'fullName': user.fullName,
        'role': user.role,
        'facilityId': user.facilityId,
        'facility': user.facilityName == null
            ? null
            : {'id': user.facilityId, 'name': user.facilityName, 'code': 'FAC'},
        'patient': user.patientId == null
            ? null
            : {'id': user.patientId, 'fullName': user.fullName},
      },
    };
  }

  Map<String, Object?> _meResponse(FakeApiUser user) {
    return {
      'id': user.id,
      'email': user.email,
      'username': user.username,
      'fullName': user.fullName,
      'role': user.role,
      'facilityId': user.facilityId,
      'phone': user.phone,
      'isActive': true,
      'createdAt': '2026-12-17T08:00:00.000Z',
      'updatedAt': '2026-12-17T08:00:00.000Z',
      'facility': user.facilityName == null
          ? null
          : {'id': user.facilityId, 'name': user.facilityName, 'code': 'FAC'},
      'patient': user.patientId == null
          ? null
          : {
              'id': user.patientId,
              'userId': user.id,
              'fullName': user.fullName,
              'birthDate': user.birthDate == null
                  ? null
                  : '${user.birthDate!}T00:00:00.000Z',
              'birthYear': user.birthDate == null
                  ? null
                  : int.tryParse(user.birthDate!.substring(0, 4)),
              'gender': user.gender,
              'bloodType': user.bloodType,
              'allergies': user.allergies,
              'municipality': user.municipality,
              'postu': user.postu,
              'suco': user.suco,
              'aldeia': user.aldeia,
              'phone': user.phone,
              'createdAt': '2026-12-17T08:00:00.000Z',
              'updatedAt': '2026-12-17T08:00:00.000Z',
            },
    };
  }
}
