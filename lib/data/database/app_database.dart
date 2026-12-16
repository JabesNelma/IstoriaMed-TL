import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import 'database_schema.dart';

/// Helper koneksi SQLite lokal IstoriaMed-TL.
///
/// Secara default memakai `databaseFactory` milik `sqflite` dan database
/// bernama stabil [databaseName]. Test dapat menyuntikkan [factory] dan [path]
/// lain (misalnya `databaseFactoryFfi` dan file sementara) tanpa mengubah
/// perilaku produksi.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.path})
    : _factory = factory ?? databaseFactory;

  static const String databaseName = AppConstants.databaseName;
  static const int schemaVersion = DatabaseSchema.version;

  final DatabaseFactory _factory;

  /// Path database opsional; default memakai folder database platform.
  final String? path;

  Database? _database;
  Future<Database>? _opening;

  bool get isOpen => _database?.isOpen ?? false;

  /// Membuka database dan menjalankan `onConfigure`, `onCreate`, atau
  /// `onUpgrade` sesuai versi schema.
  Future<Database> open() {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return Future<Database>.value(existing);
    }
    return _opening ??= _open().whenComplete(() => _opening = null);
  }

  Future<Database> _open() async {
    final databasePath =
        path ?? p.join(await _factory.getDatabasesPath(), databaseName);
    final db = await _factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: configure,
        onCreate: createSchema,
        onUpgrade: upgradeSchema,
      ),
    );
    _database = db;
    return db;
  }

  /// Menjalankan [action] dalam satu transaksi database.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await open();
    return db.transaction<T>(action);
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    _opening = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// `PRAGMA foreign_keys = ON` wajib pada setiap koneksi.
  static Future<void> configure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Membuat seluruh tabel dan index schema v1.
  ///
  /// `sqflite` sudah membungkus pemanggilan `onCreate` dalam transaksi, sehingga
  /// kegagalan salah satu statement akan me-rollback seluruh pembuatan schema.
  static Future<void> createSchema(Database db, int version) async {
    for (final statement in DatabaseSchema.createStatements) {
      await db.execute(statement);
    }
  }

  /// Kerangka migration berurutan. Belum ada migration untuk versi 2.
  ///
  /// Migration baru didaftarkan di [_migrations] dengan key versi target dan
  /// dijalankan berurutan dari `oldVersion + 1` sampai `newVersion`.
  static final Map<int, Future<void> Function(Database db)> _migrations =
      <int, Future<void> Function(Database db)>{
        // 2: _migrateToV2,
      };

  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      final migration = _migrations[version];
      if (migration == null) {
        throw StateError(
          'Migration untuk schema version $version belum tersedia.',
        );
      }
      await migration(db);
    }
  }
}
