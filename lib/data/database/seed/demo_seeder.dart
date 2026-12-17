import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_settings_keys.dart';
import '../database_schema.dart';
import 'demo_seed_data.dart';

/// Seeder akun staf demo IstoriaMed-TL.
///
/// Aturan utama:
/// - Berjalan hanya bila marker seed belum ada (instalasi database baru).
/// - Idempotent: pemanggilan ulang tidak membuat duplikasi.
/// - Sejak v0.2.0 tidak mengisi pasien fiktif, medical records, prescriptions,
///   atau notifications. Data pasien/medis mulai kosong dan diinput admin.
/// - Pemanggilan dari `AppDatabase.onCreate` berada di dalam transaksi
///   pembuatan database, sehingga kegagalan seed akan me-rollback semuanya.
abstract final class DemoSeeder {
  static const String seedMarkerValue = '2';

  /// Menjalankan seed akun staf demo bila marker belum ada.
  ///
  /// Mengembalikan `true` jika seed dijalankan, `false` jika marker sudah ada.
  static Future<bool> seedIfNeeded(DatabaseExecutor db, {DateTime? now}) async {
    final marker = await db.query(
      DatabaseSchema.appSettingsTable,
      columns: <String>['setting_value'],
      where: 'setting_key = ?',
      whereArgs: <Object?>[AppSettingsKeys.demoSeedVersion],
      limit: 1,
    );
    if (marker.isNotEmpty) {
      return false;
    }

    final seedLocal = (now ?? DateTime.now()).toLocal();
    final timestamp = seedLocal.toUtc().toIso8601String();

    for (final user in DemoSeedData.users(timestamp: timestamp)) {
      await db.insert(
        DatabaseSchema.usersTable,
        user,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final settings = <String, String>{
      AppSettingsKeys.activeUserId: AppConstants.defaultActiveUserId,
      AppSettingsKeys.locale: 'tet',
      AppSettingsKeys.themeMode: 'system',
      AppSettingsKeys.demoMode: 'true',
      AppSettingsKeys.demoSeedVersion: seedMarkerValue,
    };
    for (final entry in settings.entries) {
      await db.insert(
        DatabaseSchema.appSettingsTable,
        <String, Object?>{
          'setting_key': entry.key,
          'setting_value': entry.value,
          'updated_at': timestamp,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    return true;
  }
}
