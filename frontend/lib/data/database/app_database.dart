import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import 'database_schema.dart';
import 'migrations/migration_v2.dart';
import 'migrations/migration_v3.dart';
import 'migrations/schema_migrator.dart';
import 'seed/demo_seeder.dart';

/// Helper koneksi SQLite lokal IstoriaMed-TL.
///
/// Secara default memakai `databaseFactory` milik `sqflite` dan database
/// bernama stabil [databaseName]. Test dapat menyuntikkan [factory] dan [path]
/// lain (misalnya `databaseFactoryFfi` dan file sementara) tanpa mengubah
/// perilaku produksi.
class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    this.path,
    this.seedOnCreate = true,
    DateTime Function()? clock,
  }) : _factory = factory ?? databaseFactory,
       _clock = clock ?? DateTime.now;

  static const String databaseName = AppConstants.databaseName;
  static const int schemaVersion = DatabaseSchema.version;

  final DatabaseFactory _factory;

  /// Path database opsional; default memakai folder database platform.
  final String? path;

  /// Menjalankan [DemoSeeder] saat database baru dibuat.
  ///
  /// Test schema murni dapat menonaktifkan ini agar tabel dalam kondisi kosong.
  final bool seedOnCreate;

  final DateTime Function() _clock;

  Database? _database;
  Future<Database>? _opening;
  final StreamController<void> _writes = StreamController<void>.broadcast();

  /// Dipancarkan setelah perubahan lokal siap disinkronkan.
  Stream<void> get writes => _writes.stream;

  void notifyLocalWrite() {
    if (!_writes.isClosed) {
      _writes.add(null);
    }
  }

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
        onConfigure: _configureForOpen,
        onCreate: _onCreate,
        onUpgrade: upgradeSchema,
        onOpen: _onOpen,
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

  /// Sebelum upgrade schema, foreign key dimatikan sementara agar rebuild
  /// tabel `users` aman bagi tabel anak. Setelah upgrade selesai, `onOpen`
  /// mengaktifkannya kembali.
  static Future<void> _configureForOpen(Database db) async {
    final rows = await db.rawQuery('PRAGMA user_version');
    final currentVersion = rows.isEmpty
        ? 0
        : (rows.first['user_version'] as int? ?? 0);
    if (currentVersion >= 1 && currentVersion < schemaVersion) {
      await db.execute('PRAGMA foreign_keys = OFF');
      return;
    }
    await configure(db);
  }

  static Future<void> _onOpen(Database db) async {
    await configure(db);
  }

  /// Callback `onCreate`: membuat schema v1 lalu menjalankan seeder demo.
  Future<void> _onCreate(Database db, int version) async {
    await createSchema(db, version);
    if (seedOnCreate) {
      await DemoSeeder.seedIfNeeded(db, now: _clock());
    }
  }

  /// Membuat schema awal (v1) lalu menjalankan migration berurutan hingga
  /// [version].
  ///
  /// `sqflite` sudah membungkus pemanggilan `onCreate` dalam transaksi, sehingga
  /// kegagalan salah satu statement akan me-rollback seluruh pembuatan schema.
  static Future<void> createSchema(Database db, int version) async {
    for (final statement in DatabaseSchema.createStatements) {
      await db.execute(statement);
    }
    if (version > DatabaseSchema.baselineVersion) {
      await _migrator.migrate(db, DatabaseSchema.baselineVersion, version);
    }
  }

  /// Migration berurutan dari v1. Setiap versi target didaftarkan di
  /// [_migrations] dan dijalankan berurutan dari `oldVersion + 1` sampai
  /// `newVersion`.
  static final Map<int, SchemaMigration> _migrations = <int, SchemaMigration>{
    2: migrateToV2,
    3: migrateToV3,
  };

  static final SchemaMigrator _migrator = SchemaMigrator(_migrations);

  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) {
    return _migrator.migrate(db, oldVersion, newVersion);
  }
}
