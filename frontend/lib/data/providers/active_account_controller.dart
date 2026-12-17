import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_settings_keys.dart';
import '../../core/policy/role_policy.dart';
import '../database/app_database.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../repositories/app_settings_repository.dart';
import '../repositories/user_repository.dart';

/// Provider state akun aktif aplikasi.
///
/// Akun aktif disimpan di tabel `app_settings` dan dimuat sebagai model
/// [User] typed. Pergantian role demo mengganti akun aktif ke akun dummy
/// dengan role tersebut; role pada baris pengguna tidak pernah diubah.
class ActiveAccountController extends ChangeNotifier {
  ActiveAccountController({
    required AppDatabase database,
    UserRepository? userRepository,
    AppSettingsRepository? settingsRepository,
  }) : database = database,
       _userRepository = userRepository ?? UserRepository(database),
       _settingsRepository =
           settingsRepository ?? AppSettingsRepository(database);

  /// Koneksi database yang dipakai controller ini, agar fitur dapat membuat
  /// repository typed tanpa mengakses SQL langsung dari widget.
  final AppDatabase database;

  final UserRepository _userRepository;
  final AppSettingsRepository _settingsRepository;

  User? _activeUser;
  bool _isLoading = false;
  Object? _error;

  User? get activeUser => _activeUser;
  String? get activeUserId => _activeUser?.id;
  UserRole? get role => _activeUser?.role;
  bool get isLoading => _isLoading;
  Object? get error => _error;
  bool get hasActiveUser => _activeUser != null;

  /// Memuat akun aktif dari `app_settings`.
  ///
  /// Jika setting belum ada, memakai [AppConstants.defaultActiveUserId].
  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final configuredId =
          await _settingsRepository.getActiveUserId() ??
          AppConstants.defaultActiveUserId;
      // Database lama atau reset dapat menunjuk akun yang sudah tidak ada.
      // Fallback ke akun staf demo (admin lebih dulu) agar aplikasi tetap
      // dapat dibuka; data pasien kosong disesuaikan lewat layar role.
      var user = await _userRepository.findById(configuredId);
      user ??= await _findFallbackAccount();
      if (user == null) {
        throw StateError('Akun aktif tidak ditemukan: $configuredId');
      }
      _activeUser = user;
    } catch (error) {
      _activeUser = null;
      _error = error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengganti akun aktif ke pengguna tertentu lalu menyimpannya.
  Future<void> setActiveUser(String userId) async {
    final user = await _userRepository.findById(userId);
    if (user == null) {
      throw ArgumentError.value(userId, 'userId', 'Pengguna tidak ditemukan');
    }
    await _settingsRepository.setActiveUserId(user.id);
    _activeUser = user;
    _error = null;
    notifyListeners();
  }

  /// Menghapus sesi akun aktif tanpa menghapus data lokal.
  Future<void> clearActiveUser() async {
    await _settingsRepository.deleteValue(AppSettingsKeys.activeUserId);
    _activeUser = null;
    _error = null;
    notifyListeners();
  }

  Future<User?> _findFallbackAccount() async {
    for (final role in <UserRole>[
      UserRole.admin,
      UserRole.doctor,
      UserRole.nurse,
      UserRole.midwife,
      UserRole.patient,
    ]) {
      final accounts = await _userRepository.findByRole(role);
      if (accounts.isNotEmpty) {
        return accounts.first;
      }
    }
    return null;
  }

  /// Apakah tersedia setidaknya satu akun untuk [role].
  Future<bool> hasAccountForRole(UserRole role) async {
    final accounts = await _userRepository.findByRole(role);
    return accounts.isNotEmpty;
  }

  /// Mengganti akun aktif ke akun dummy sesuai [role].
  Future<void> switchToRole(UserRole role) async {
    final accounts = await _userRepository.findByRole(role);
    if (accounts.isEmpty) {
      throw StateError('Tidak ada akun untuk role ${role.dbValue}');
    }
    await setActiveUser(accounts.first.id);
  }

  /// Apakah akun aktif memiliki [capability] menurut [RolePolicy].
  bool can(AppCapability capability) {
    final currentRole = _activeUser?.role;
    if (currentRole == null) {
      return false;
    }
    return RolePolicy.can(currentRole, capability);
  }

  Set<AppCapability> get capabilities {
    final currentRole = _activeUser?.role;
    if (currentRole == null) {
      return const <AppCapability>{};
    }
    return RolePolicy.capabilitiesFor(currentRole);
  }
}
