import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_settings_keys.dart';
import '../database/database_schema.dart';
import 'base_repository.dart';

/// Repository key-value untuk tabel `app_settings`.
class AppSettingsRepository extends BaseRepository {
  AppSettingsRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<String?> getValue(String key) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.appSettingsTable,
      columns: <String>['setting_value'],
      where: 'setting_key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['setting_value'] as String?;
  }

  Future<void> setValue(String key, String value) async {
    final db = await this.db;
    final timestamp = _clock().toUtc().toIso8601String();
    await db.insert(
      DatabaseSchema.appSettingsTable,
      <String, Object?>{
        'setting_key': key,
        'setting_value': value,
        'updated_at': timestamp,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteValue(String key) async {
    final db = await this.db;
    await db.delete(
      DatabaseSchema.appSettingsTable,
      where: 'setting_key = ?',
      whereArgs: <Object?>[key],
    );
  }

  Future<String?> getActiveUserId() {
    return getValue(AppSettingsKeys.activeUserId);
  }

  Future<void> setActiveUserId(String userId) {
    return setValue(AppSettingsKeys.activeUserId, userId);
  }
}
