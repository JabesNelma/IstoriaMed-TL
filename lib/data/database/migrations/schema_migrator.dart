import 'package:sqflite/sqflite.dart';

/// Fungsi satu langkah migration schema.
typedef SchemaMigration = Future<void> Function(Database db);

/// Menjalankan migration schema secara berurutan berdasarkan versi target.
///
/// Versi schema v1 adalah baseline fase 1 sehingga registry produksi saat ini
/// kosong. Runner ini tetap diuji dengan migration sintetis agar penambahan
/// versi berikutnya aman dan terverifikasi.
class SchemaMigrator {
  const SchemaMigrator(this.migrations);

  /// Mapping versi target ke langkah migration yang mengubah schema menjadi
  /// versi tersebut.
  final Map<int, SchemaMigration> migrations;

  /// Menjalankan migration dari [oldVersion] sampai [newVersion].
  ///
  /// Melempar [ArgumentError] bila database lebih baru dari aplikasi dan
  /// [StateError] bila langkah migration untuk suatu versi belum tersedia.
  Future<void> migrate(Database db, int oldVersion, int newVersion) async {
    if (oldVersion > newVersion) {
      throw ArgumentError(
        'Versi database ($oldVersion) lebih baru dari versi aplikasi '
        '($newVersion).',
      );
    }
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      final migration = migrations[version];
      if (migration == null) {
        throw StateError(
          'Migration untuk schema version $version belum tersedia.',
        );
      }
      await migration(db);
    }
  }
}
