import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/data/api/api_client.dart';
import 'package:istoriamed_tl/data/api/token_store.dart';
import 'package:istoriamed_tl/data/auth/auth_controller.dart';
import 'package:istoriamed_tl/data/database/app_database.dart';
import 'package:istoriamed_tl/data/models/enums.dart';
import 'package:istoriamed_tl/data/providers/active_account_controller.dart';
import 'package:istoriamed_tl/data/providers/locale_controller.dart';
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
  late AuthController authController;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'istoriamed_tl_auth_widget_',
    );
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
    final api = ApiClient(
      baseUrl: 'http://localhost:3000',
      httpClient: backend.client,
      tokenStore: tokenStore,
    );
    authController = AuthController(
      api: api,
      database: database,
      activeAccountController: accountController,
      autoValidate: false,
    );
  });

  tearDown(() async {
    authController.dispose();
    accountController.dispose();
    await database.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      IstoriaMedApp(
        activeAccountController: accountController,
        authController: authController,
        localeController: LocaleController(initialLocale: const Locale('id')),
        showRoleSelectionOnStart: false,
      ),
    );
    await settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('halaman awal adalah autentikasi nyata, bukan role picker', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byKey(const ValueKey<String>('auth-page')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('role-selection-page')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('auth-login-form')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('auth-open-register')),
      findsOneWidget,
    );
  });

  testWidgets(
    'register publik mengirim biodata tanpa role, auto-login, masuk Beranda pasien, logout kembali ke Login',
    (tester) async {
      await pumpApp(tester);
      await tapKey(tester, 'auth-open-register');
      expect(
        find.byKey(const ValueKey<String>('auth-register-form')),
        findsOneWidget,
      );
      // Tidak ada pilihan role pada form register publik.
      expect(find.text('Dokter'), findsNothing);
      expect(find.text('Admin Rumah Sakit'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-full-name')),
        'Maria Pasien Baru',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-birth-date')),
        '1995-04-12',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-allergies')),
        'Penicillin',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-municipality')),
        'Dili',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-email')),
        'maria.baru@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-username')),
        'mariabaru',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('auth-register-password')),
        'SecretPass123',
      );
      await tapKey(tester, 'auth-register-submit');

      expect(authController.status, AuthStatus.authenticated);
      expect(backend.registerRequests, hasLength(1));
      final body = backend.registerRequests.single;
      expect(body.containsKey('role'), isFalse);
      expect(body['fullName'], 'Maria Pasien Baru');
      expect(body['birthDate'], '1995-04-12');
      expect(body['municipality'], 'Dili');

      final stored = await tester.runAsync(
        () => UserRepository(
          database,
        ).findById(authController.session!.localUserId),
      );
      expect(stored!.role, UserRole.patient);
      expect(stored.fullName, 'Maria Pasien Baru');
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('medical-exam-button')),
        findsNothing,
      );

      // Logout dari Profil.
      final profileTab = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      );
      await tester.tap(profileTab);
      await settle(tester);
      await tapKey(tester, 'profile-logout-button');
      await tapKey(tester, 'profile-logout-confirm');

      expect(authController.status, AuthStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
      expect(find.byKey(const ValueKey<String>('auth-page')), findsOneWidget);
    },
  );

  testWidgets('login dokter membuka shell tenaga medis dengan tombol +', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-identifier')),
      'doctor',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-password')),
      'DoctorPass123',
    );
    await tapKey(tester, 'auth-login-submit');

    expect(authController.status, AuthStatus.authenticated);
    expect(accountController.role, UserRole.doctor);
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('login admin menampilkan Total Pasien dari /patients/stats', (
    tester,
  ) async {
    backend.totalPatients = 42;
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-identifier')),
      'admin',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-password')),
      'AdminPass123',
    );
    await tapKey(tester, 'auth-login-submit');

    expect(accountController.role, UserRole.admin);
    expect(
      find.byKey(const ValueKey<String>('admin-overview-page')),
      findsOneWidget,
    );
    expect(authController.session!.serverRole, 'HOSPITAL_ADMIN');
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('admin-stats-total')))
          .data,
      '42',
    );
    expect(find.text('Total Pasien'), findsOneWidget);
  });

  testWidgets('login gagal menampilkan pesan error kredensial', (tester) async {
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-identifier')),
      'doctor',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-password')),
      'salah-password',
    );
    await tapKey(tester, 'auth-login-submit');
    expect(find.byKey(const ValueKey<String>('auth-error')), findsOneWidget);
    expect(find.text('Email/username atau password salah.'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('auth-page')), findsOneWidget);
  });

  testWidgets('offline setelah pernah login tetap membuka shell data lokal', (
    tester,
  ) async {
    // Login dulu saat online.
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-identifier')),
      'doctor',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-password')),
      'DoctorPass123',
    );
    await tapKey(tester, 'auth-login-submit');
    expect(authController.status, AuthStatus.authenticated);

    // Restart aplikasi dalam kondisi offline dengan token/sesi lokal.
    authController.dispose();
    backend.offline = true;
    final offlineApi = ApiClient(
      baseUrl: 'http://localhost:3000',
      httpClient: backend.client,
      tokenStore: tokenStore,
    );
    authController = AuthController(
      api: offlineApi,
      database: database,
      activeAccountController: accountController,
      autoValidate: false,
    );
    await tester.pumpWidget(
      IstoriaMedApp(
        key: UniqueKey(),
        activeAccountController: accountController,
        authController: authController,
        localeController: LocaleController(initialLocale: const Locale('id')),
        showRoleSelectionOnStart: false,
      ),
    );
    await settle(tester);

    expect(authController.status, AuthStatus.authenticated);
    expect(find.byKey(const ValueKey<String>('auth-page')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('medical-exam-button')),
      findsOneWidget,
    );
  });
}
