import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/core/constants/app_settings_keys.dart';
import 'package:istoriamed_tl/data/api/api_client.dart';
import 'package:istoriamed_tl/data/api/token_store.dart';
import 'package:istoriamed_tl/data/auth/auth_controller.dart';
import 'package:istoriamed_tl/data/auth/server_roles.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/repositories/app_settings_repository.dart';
import 'package:istoriamed_tl/data/repositories/user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../helpers/fake_api_backend.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase database;
  late ActiveAccountController accountController;
  late FakeApiBackend backend;
  late MemoryTokenStore tokenStore;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('istoriamed_tl_auth_test_');
    database = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, AppDatabase.databaseName),
      clock: () => DateTime.utc(2026, 12, 17, 9, 0),
    );
    await database.open();
    accountController = ActiveAccountController(database: database);
    await accountController.load();
    backend = FakeApiBackend();
    tokenStore = MemoryTokenStore();
  });

  tearDown(() async {
    accountController.dispose();
    await database.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  AuthController buildController({bool offline = false}) {
    backend.offline = offline;
    final api = ApiClient(
      baseUrl: 'http://localhost:3000',
      httpClient: backend.client,
      tokenStore: tokenStore,
    );
    return AuthController(
      api: api,
      database: database,
      activeAccountController: accountController,
      autoValidate: false,
    );
  }

  test('initialize tanpa token menghasilkan unauthenticated', () async {
    final auth = buildController();
    await auth.initialize();
    expect(auth.status, AuthStatus.unauthenticated);
  });

  test(
    'register publik membuat PATIENT + profil pasien lalu auto-login',
    () async {
      final auth = buildController();
      await auth.initialize();
      expect(auth.status, AuthStatus.unauthenticated);

      final ok = await auth.register(
        RegisterRequest(
          email: 'maria@example.com',
          username: 'maria01',
          password: 'SecretPass123',
          fullName: 'Maria Soares',
          birthDate: DateTime(1995, 4, 12),
          gender: 'female',
          bloodType: 'O+',
          allergies: 'Penicillin',
          municipality: 'Dili',
          phone: '70000000',
        ),
      );
      expect(ok, isTrue);
      expect(auth.status, AuthStatus.authenticated);
      expect(auth.session!.serverRole, 'PATIENT');
      expect(auth.serverRole, ServerRole.patient);
      expect(backend.registerRequests, hasLength(1));
      expect(backend.registerRequests.single.containsKey('role'), isFalse);

      final tokens = await tokenStore.read();
      expect(tokens, isNotNull);
      expect(tokens!.accessToken, isNotEmpty);
      expect(tokens.refreshToken, isNotEmpty);

      final user = await UserRepository(
        database,
      ).findById(auth.session!.localUserId);
      expect(user, isNotNull);
      expect(user!.role, UserRole.patient);
      expect(user.fullName, 'Maria Soares');
      expect(user.birthDate, DateTime(1995, 4, 12));
      expect(user.birthYear, 1995);
      expect(user.gender, Gender.female);
      expect(user.bloodType, BloodType.oPositive);
      expect(user.syncStatus, SyncStatus.synced);
      expect(accountController.role, UserRole.patient);
      expect(accountController.activeUserId, user.id);

      final sessionRaw = await AppSettingsRepository(
        database,
      ).getValue(AppSettingsKeys.authSession);
      expect(jsonDecode(sessionRaw!)['serverRole'], 'PATIENT');
    },
  );

  test(
    'login mengarahkan role sesuai server (doctor/admin/super admin)',
    () async {
      final auth = buildController();
      await auth.initialize();
      expect(
        await auth.login(identifier: 'doctor', password: 'DoctorPass123'),
        isTrue,
      );
      expect(accountController.role, UserRole.doctor);
      expect(auth.session!.facilityName, 'HNGV Dili');

      await auth.logout();
      expect(auth.status, AuthStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
      expect(accountController.activeUser, isNull);

      expect(
        await auth.login(
          identifier: 'admin@example.com',
          password: 'AdminPass123',
        ),
        isTrue,
      );
      expect(accountController.role, UserRole.admin);
      expect(auth.serverRole, ServerRole.hospitalAdmin);

      await auth.logout();
      expect(
        await auth.login(identifier: 'super', password: 'SuperPass123'),
        isTrue,
      );
      expect(accountController.role, UserRole.admin);
      expect(auth.session!.serverRole, 'SUPER_ADMIN');
      expect(auth.serverRole, ServerRole.superAdmin);
    },
  );

  test('login salah menampilkan error kredensial', () async {
    final auth = buildController();
    await auth.initialize();
    final ok = await auth.login(identifier: 'doctor', password: 'salah');
    expect(ok, isFalse);
    expect(auth.status, AuthStatus.unauthenticated);
    expect(auth.errorKind, AuthErrorKind.invalidCredentials);
  });

  test('offline setelah pernah login memakai sesi dan data lokal', () async {
    final auth = buildController();
    await auth.initialize();
    expect(
      await auth.register(
        RegisterRequest(
          email: 'offline@example.com',
          username: 'offline01',
          password: 'SecretPass123',
          fullName: 'Pasien Offline',
          birthDate: DateTime(1999, 1, 2),
        ),
      ),
      isTrue,
    );
    final localUserId = auth.session!.localUserId;

    // Simulasikan restart aplikasi dalam airplane mode.
    final offlineAuth = buildController(offline: true);
    await offlineAuth.initialize();
    expect(offlineAuth.status, AuthStatus.authenticated);
    expect(offlineAuth.session!.localUserId, localUserId);
    expect(accountController.activeUserId, localUserId);
    final cached = await UserRepository(database).findById(localUserId);
    expect(cached!.fullName, 'Pasien Offline');

    // Validasi online aman gagal tanpa menghapus sesi.
    final validated = await offlineAuth.validateSession();
    expect(validated, isFalse);
    expect(offlineAuth.status, AuthStatus.authenticated);
  });

  test('refresh token dipakai saat access token ditolak 401', () async {
    final auth = buildController();
    await auth.initialize();
    await auth.login(identifier: 'doctor', password: 'DoctorPass123');
    // Cari token akses lama yang valid lalu palsukan agar 401.
    final tokens = await tokenStore.read();
    backend.accessTokens.remove(tokens!.accessToken);
    final refreshed = await auth.validateSession();
    expect(refreshed, isTrue);
    final newTokens = await tokenStore.read();
    expect(newTokens!.accessToken, isNot(tokens.accessToken));
  });
}
