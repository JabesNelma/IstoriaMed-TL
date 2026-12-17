import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_settings_keys.dart';
import '../../core/utils/date_codec.dart';
import '../api/api_client.dart';
import '../api/token_store.dart';
import '../database/app_database.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../providers/active_account_controller.dart';
import '../repositories/app_settings_repository.dart';
import 'server_roles.dart';

enum AuthStatus { initializing, unauthenticated, authenticated }

enum AuthErrorKind {
  none,
  invalidCredentials,
  conflict,
  validation,
  network,
  unauthorized,
  unknown,
}

class RegisterRequest {
  const RegisterRequest({
    required this.email,
    required this.username,
    required this.password,
    required this.fullName,
    this.birthDate,
    this.gender,
    this.bloodType,
    this.allergies,
    this.municipality,
    this.postu,
    this.suco,
    this.aldeia,
    this.phone,
  });

  final String email;
  final String username;
  final String password;
  final String fullName;
  final DateTime? birthDate;
  final String? gender;
  final String? bloodType;
  final String? allergies;
  final String? municipality;
  final String? postu;
  final String? suco;
  final String? aldeia;
  final String? phone;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'email': email.trim(),
      'username': username.trim(),
      'password': password,
      'fullName': fullName.trim(),
      if (birthDate != null) 'birthDate': DateCodec.formatDateOnly(birthDate),
      if (_nonEmpty(gender)) 'gender': gender!.trim(),
      if (_nonEmpty(bloodType)) 'bloodType': bloodType!.trim(),
      if (_nonEmpty(allergies)) 'allergies': allergies!.trim(),
      if (_nonEmpty(municipality)) 'municipality': municipality!.trim(),
      if (_nonEmpty(postu)) 'postu': postu!.trim(),
      if (_nonEmpty(suco)) 'suco': suco!.trim(),
      if (_nonEmpty(aldeia)) 'aldeia': aldeia!.trim(),
      if (_nonEmpty(phone)) 'phone': phone!.trim(),
    };
  }

  static bool _nonEmpty(String? value) =>
      value != null && value.trim().isNotEmpty;
}

class AuthSession {
  const AuthSession({
    required this.serverUserId,
    required this.serverRole,
    required this.localUserId,
    this.patientId,
    required this.fullName,
    required this.email,
    required this.username,
    this.facilityId,
    this.facilityName,
  });

  final String serverUserId;
  final String serverRole;
  final String localUserId;
  final String? patientId;
  final String fullName;
  final String email;
  final String username;
  final String? facilityId;
  final String? facilityName;

  AuthSession copyWith({
    String? fullName,
    String? serverRole,
    String? facilityId,
    String? facilityName,
  }) {
    return AuthSession(
      serverUserId: serverUserId,
      serverRole: serverRole ?? this.serverRole,
      localUserId: localUserId,
      patientId: patientId,
      fullName: fullName ?? this.fullName,
      email: email,
      username: username,
      facilityId: facilityId ?? this.facilityId,
      facilityName: facilityName ?? this.facilityName,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'serverUserId': serverUserId,
    'serverRole': serverRole,
    'localUserId': localUserId,
    'patientId': patientId,
    'fullName': fullName,
    'email': email,
    'username': username,
    'facilityId': facilityId,
    'facilityName': facilityName,
  };

  static AuthSession? tryFromJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final serverUserId = decoded['serverUserId'];
      final serverRole = decoded['serverRole'];
      final localUserId = decoded['localUserId'];
      if (serverUserId is! String ||
          serverRole is! String ||
          localUserId is! String) {
        return null;
      }
      return AuthSession(
        serverUserId: serverUserId,
        serverRole: serverRole,
        localUserId: localUserId,
        patientId: decoded['patientId'] as String?,
        fullName: decoded['fullName'] as String? ?? '',
        email: decoded['email'] as String? ?? '',
        username: decoded['username'] as String? ?? '',
        facilityId: decoded['facilityId'] as String?,
        facilityName: decoded['facilityName'] as String?,
      );
    } on FormatException {
      return null;
    }
  }
}

/// Controller autentikasi nyata ke backend NestJS.
///
/// Setelah login/register, token disimpan aman lewat [TokenStore], data
/// pengguna di-cache ke SQLite lokal, dan aktif sebagai akun aktif sehingga
/// aplikasi tetap bisa dibuka offline setelah pernah login.
class AuthController extends ChangeNotifier {
  AuthController({
    required this.api,
    required this.database,
    required this.activeAccountController,
    this.autoValidate = true,
  });

  final ApiClient api;
  final AppDatabase database;
  final ActiveAccountController activeAccountController;
  final bool autoValidate;

  AuthStatus _status = AuthStatus.initializing;
  AuthSession? _session;
  bool _busy = false;
  AuthErrorKind _errorKind = AuthErrorKind.none;
  String? _errorDetail;
  bool _initialized = false;

  AuthStatus get status => _status;
  AuthSession? get session => _session;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isBusy => _busy;
  AuthErrorKind get errorKind => _errorKind;
  String? get errorDetail => _errorDetail;
  ServerRole? get serverRole => ServerRole.tryParse(_session?.serverRole);

  void clearError() {
    _errorKind = AuthErrorKind.none;
    _errorDetail = null;
    notifyListeners();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _status = AuthStatus.initializing;
    notifyListeners();
    try {
      await api.loadTokens();
      final tokens = await api.readTokens();
      if (tokens == null) {
        await _setUnauthenticated();
        return;
      }
      final settings = AppSettingsRepository(database);
      final storedSession = AuthSession.tryFromJson(
        await settings.getValue(AppSettingsKeys.authSession),
      );
      if (storedSession == null) {
        await _setUnauthenticated();
        return;
      }
      final existing = await _findLocalUser(storedSession.localUserId);
      if (existing == null) {
        await _setUnauthenticated();
        return;
      }
      await activeAccountController.setActiveUser(existing);
      _session = storedSession;
      _status = AuthStatus.authenticated;
      _busy = false;
      _errorKind = AuthErrorKind.none;
      notifyListeners();
      if (autoValidate) {
        unawaited(validateSession());
      }
    } catch (_) {
      await _setUnauthenticated();
    }
  }

  Future<String?> _findLocalUser(String id) async {
    final db = await database.open();
    final rows = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['id'],
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['id'] as String;
  }

  Future<void> _setUnauthenticated() async {
    _session = null;
    _status = AuthStatus.unauthenticated;
    _busy = false;
    notifyListeners();
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    if (_busy) return false;
    _busy = true;
    _errorKind = AuthErrorKind.none;
    _errorDetail = null;
    notifyListeners();
    try {
      final response = await api.postJson(
        '/auth/login',
        body: <String, String>{
          'identifier': identifier.trim(),
          'password': password,
        },
        auth: false,
      );
      await _acceptAuthResponse(response, fallbackToMe: true);
      _busy = false;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiNetworkException catch (error) {
      _handleError(AuthErrorKind.network, error.message);
    } on ApiException catch (error) {
      _handleError(_kindForStatus(error.statusCode), error.message);
    } catch (error) {
      _handleError(AuthErrorKind.unknown, error.toString());
    }
    _busy = false;
    notifyListeners();
    return false;
  }

  Future<bool> register(RegisterRequest request) async {
    if (_busy) return false;
    _busy = true;
    _errorKind = AuthErrorKind.none;
    _errorDetail = null;
    notifyListeners();
    try {
      final response = await api.postJson(
        '/auth/register',
        body: request.toJson(),
        auth: false,
      );
      await _acceptAuthResponse(response, fallbackToMe: true);
      _busy = false;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiNetworkException catch (error) {
      _handleError(AuthErrorKind.network, error.message);
    } on ApiException catch (error) {
      _handleError(_kindForStatus(error.statusCode), error.message);
    } catch (error) {
      _handleError(AuthErrorKind.unknown, error.toString());
    }
    _busy = false;
    notifyListeners();
    return false;
  }

  Future<void> _acceptAuthResponse(
    dynamic response, {
    bool fallbackToMe = false,
  }) async {
    if (response is! Map) {
      throw ApiException(500, 'Respons autentikasi tidak valid');
    }
    final access = response['accessToken'];
    final refresh = response['refreshToken'];
    if (access is! String || refresh is! String) {
      throw ApiException(500, 'Token autentikasi tidak lengkap');
    }
    await api.saveTokens(
      AuthTokens(accessToken: access, refreshToken: refresh),
    );
    try {
      final me = await api.getJson('/auth/me');
      await _cacheMeAndSetSession(me);
    } catch (error) {
      if (fallbackToMe && error is ApiNetworkException) {
        final user = response['user'];
        if (user is Map) {
          await _cacheAuthResponseUser(user);
          return;
        }
      }
      await api.clearTokens();
      rethrow;
    }
  }

  Future<void> _cacheMeAndSetSession(dynamic me) async {
    if (me is! Map) {
      throw ApiException(500, 'Profil /auth/me tidak valid');
    }
    final serverRoleRaw = me['role'] as String?;
    final serverRole = ServerRole.tryParse(serverRoleRaw);
    final localRole = serverRole?.localRole ?? UserRole.patient;
    final facility = me['facility'];
    final facilityId = me['facilityId'] as String?;
    final facilityName = facility is Map ? facility['name'] as String? : null;
    final patientRaw = me['patient'];
    final patient = patientRaw is Map ? patientRaw : null;

    final localId = localRole == UserRole.patient && patient != null
        ? (patient['id'] as String? ?? me['id'] as String)
        : me['id'] as String;
    final now = DateTime.now().toUtc();
    final createdAt = _parseTimestamp(me['createdAt']) ?? now;
    final updatedAt = _parseTimestamp(me['updatedAt']) ?? now;

    final fields = <String, Object?>{};
    if (localRole == UserRole.patient && patient != null) {
      fields['full_name'] =
          patient['fullName'] as String? ?? me['fullName'] as String? ?? '';
      fields['birth_date'] = _dateOnly(patient['birthDate']);
      fields['birth_year'] = patient['birthYear'] as int?;
      fields['gender'] = _normalizeGender(patient['gender'] as String?);
      fields['blood_type'] = patient['bloodType'] as String?;
      fields['allergies'] = patient['allergies'] as String?;
      fields['municipality'] = patient['municipality'] as String?;
      fields['postu'] = patient['postu'] as String?;
      fields['suco'] = patient['suco'] as String?;
      fields['aldeia'] = patient['aldeia'] as String?;
      fields['phone'] = patient['phone'] as String? ?? me['phone'] as String?;
      fields['medical_license_no'] = null;
      fields['facility_name'] = facilityName;
    } else {
      fields['full_name'] = me['fullName'] as String? ?? '';
      fields['birth_date'] = null;
      fields['birth_year'] = null;
      fields['gender'] = null;
      fields['blood_type'] = null;
      fields['allergies'] = null;
      fields['municipality'] = null;
      fields['postu'] = null;
      fields['suco'] = null;
      fields['aldeia'] = null;
      fields['phone'] = me['phone'] as String?;
      fields['medical_license_no'] = me['medicalLicenseNo'] as String?;
      fields['facility_name'] = facilityName;
    }

    final db = await database.open();
    final existing = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[localId],
      limit: 1,
    );
    await db.transaction((txn) async {
      if (existing.isEmpty) {
        await txn.insert(DatabaseSchema.usersTable, <String, Object?>{
          'id': localId,
          ...fields,
          'fingerprint_token': null,
          'role': localRole.dbValue,
          'is_demo': 0,
          'created_at': DateCodec.formatTimestamp(createdAt),
          'updated_at': DateCodec.formatTimestamp(updatedAt),
          'client_id': localId,
          'remote_id': localId,
          'sync_status': SyncStatus.synced.dbValue,
          'sync_version': 0,
          'deleted_at': null,
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      } else {
        await txn.update(
          DatabaseSchema.usersTable,
          <String, Object?>{
            ...fields,
            'role': localRole.dbValue,
            'updated_at': DateCodec.formatTimestamp(updatedAt),
            'sync_status': SyncStatus.synced.dbValue,
          },
          where: 'id = ?',
          whereArgs: <Object?>[localId],
        );
      }
    });
    await activeAccountController.setActiveUser(localId);
    final session = AuthSession(
      serverUserId: me['id'] as String,
      serverRole: serverRoleRaw ?? localRole.dbValue.toUpperCase(),
      localUserId: localId,
      patientId: patient?['id'] as String?,
      fullName: fields['full_name'] as String? ?? '',
      email: me['email'] as String? ?? '',
      username: me['username'] as String? ?? '',
      facilityId: facilityId,
      facilityName: facilityName,
    );
    _session = session;
    await AppSettingsRepository(
      database,
    ).setValue(AppSettingsKeys.authSession, jsonEncode(session.toJson()));
  }

  Future<void> _cacheAuthResponseUser(Map user) async {
    final role = ServerRole.toLocal(user['role'] as String?);
    final patient = user['patient'];
    final localId = role == UserRole.patient && patient is Map
        ? (patient['id'] as String? ?? user['id'] as String)
        : user['id'] as String;
    final facility = user['facility'];
    final facilityName = facility is Map ? facility['name'] as String? : null;
    final now = DateCodec.formatTimestamp(DateTime.now().toUtc())!;
    final db = await database.open();
    final existing = await db.query(
      DatabaseSchema.usersTable,
      columns: <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[localId],
      limit: 1,
    );
    final fields = <String, Object?>{
      'full_name': role == UserRole.patient && patient is Map
          ? (patient['fullName'] as String? ??
                user['fullName'] as String? ??
                '')
          : (user['fullName'] as String? ?? ''),
      'phone': user['phone'] as String?,
      'facility_name': facilityName,
      'role': role.dbValue,
      'updated_at': now,
    };
    if (existing.isEmpty) {
      await db.insert(DatabaseSchema.usersTable, <String, Object?>{
        'id': localId,
        'birth_date': null,
        'birth_year': null,
        'gender': null,
        'blood_type': null,
        'allergies': null,
        'municipality': null,
        'postu': null,
        'suco': null,
        'aldeia': null,
        'medical_license_no': null,
        ...fields,
        'fingerprint_token': null,
        'is_demo': 0,
        'created_at': now,
        'client_id': localId,
        'remote_id': localId,
        'sync_status': SyncStatus.synced.dbValue,
        'sync_version': 0,
        'deleted_at': null,
      });
    } else {
      await db.update(
        DatabaseSchema.usersTable,
        fields,
        where: 'id = ?',
        whereArgs: <Object?>[localId],
      );
    }
    await activeAccountController.setActiveUser(localId);
    final session = AuthSession(
      serverUserId: user['id'] as String,
      serverRole: user['role'] as String? ?? role.dbValue.toUpperCase(),
      localUserId: localId,
      patientId: patient is Map ? patient['id'] as String? : null,
      fullName: fields['full_name'] as String? ?? '',
      email: user['email'] as String? ?? '',
      username: user['username'] as String? ?? '',
      facilityId: user['facilityId'] as String?,
      facilityName: facilityName,
    );
    _session = session;
    await AppSettingsRepository(
      database,
    ).setValue(AppSettingsKeys.authSession, jsonEncode(session.toJson()));
  }

  /// Validasi sesi ke `/auth/me` bila online; aman saat offline (data lokal
  /// tetap dipakai).
  Future<bool> validateSession() async {
    if (_status != AuthStatus.authenticated) return false;
    if (!await api.hasSession) return false;
    try {
      final me = await api.getJson('/auth/me');
      await _cacheMeAndSetSession(me);
      notifyListeners();
      return true;
    } on ApiNetworkException {
      return false;
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _clearLocalSession();
        return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    if (_busy) return;
    _busy = true;
    notifyListeners();
    try {
      final tokens = await api.readTokens();
      if (tokens != null) {
        await api.postJson(
          '/auth/logout',
          body: <String, String>{'refreshToken': tokens.refreshToken},
        );
      }
    } catch (_) {
      // Logout lokal tetap dilakukan saat offline/token kadaluarsa.
    }
    await _clearLocalSession();
    _busy = false;
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    await api.clearTokens();
    await AppSettingsRepository(
      database,
    ).deleteValue(AppSettingsKeys.authSession);
    await activeAccountController.clearActiveUser();
    _session = null;
    _status = AuthStatus.unauthenticated;
  }

  AuthErrorKind _kindForStatus(int status) {
    return switch (status) {
      400 || 422 => AuthErrorKind.validation,
      401 => AuthErrorKind.invalidCredentials,
      403 => AuthErrorKind.unauthorized,
      409 => AuthErrorKind.conflict,
      _ => AuthErrorKind.unknown,
    };
  }

  void _handleError(AuthErrorKind kind, String detail) {
    _errorKind = kind;
    _errorDetail = detail;
  }

  static DateTime? _parseTimestamp(Object? raw) {
    if (raw is! String) return null;
    return DateCodec.parseTimestamp(raw);
  }

  static String? _dateOnly(Object? raw) {
    if (raw is! String || raw.length < 10) return null;
    final candidate = raw.substring(0, 10);
    try {
      final date = DateCodec.parseDateOnly(candidate);
      return DateCodec.formatDateOnly(date);
    } on FormatException {
      return null;
    }
  }

  static String? _normalizeGender(String? raw) {
    if (raw == null) return null;
    final value = raw.trim().toLowerCase();
    if (const <String>{'male', 'female', 'other', 'unknown'}.contains(value)) {
      return value;
    }
    return null;
  }
}
