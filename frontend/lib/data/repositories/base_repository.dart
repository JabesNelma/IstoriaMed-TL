import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

/// Basis repository data lokal.
///
/// Seluruh akses SQL dari fitur harus melalui repository, bukan widget. Helper
/// ini menyediakan koneksi database dan jalur transaksi tanpa menambahkan SQL
/// di layer UI.
abstract class BaseRepository {
  BaseRepository(this.database);

  final AppDatabase database;

  Future<Database> get db => database.open();

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return database.transaction<T>(action);
  }
}
