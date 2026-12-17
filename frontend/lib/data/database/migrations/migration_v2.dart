import 'package:sqflite/sqflite.dart';

import '../database_schema.dart';

/// Migration schema v1 -> v2:
/// - memperluas CHECK role pengguna dengan `admin` melalui rebuild tabel
///   `users` (SQLite tidak mendukung ALTER CHECK);
/// - menambahkan tabel operasional `medicine_stocks` dan `doctor_schedules`
///   beserta indeksnya.
///
/// Rebuild berjalan saat foreign key dimatikan sementara oleh
/// `AppDatabase` pada proses upgrade, lalu diverifikasi ulang. Seluruh baris
/// lama disalin utuh.
Future<void> migrateToV2(Database db) async {
  await _rebuildUsersWithAdminRole(db);
  for (final statement in DatabaseSchema.v2CreateStatements) {
    await db.execute(statement);
  }
}

Future<void> _rebuildUsersWithAdminRole(Database db) async {
  await db.execute('DROP TABLE IF EXISTS users_v2_migration');
  await db.execute('''
CREATE TABLE users_v2_migration (
  id TEXT PRIMARY KEY NOT NULL,
  full_name TEXT NOT NULL,
  birth_date TEXT,
  birth_year INTEGER,
  gender TEXT CHECK (gender IN ('male', 'female', 'other', 'unknown')),
  blood_type TEXT CHECK (
    blood_type IS NULL OR
    blood_type IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')
  ),
  allergies TEXT,
  municipality TEXT,
  postu TEXT,
  suco TEXT,
  aldeia TEXT,
  phone TEXT,
  fingerprint_token TEXT UNIQUE,
  role TEXT NOT NULL CHECK (
    role IN ('patient', 'doctor', 'nurse', 'midwife', 'admin')
  ),
  medical_license_no TEXT,
  facility_name TEXT,
  is_demo INTEGER NOT NULL DEFAULT 0 CHECK (is_demo IN (0, 1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  CHECK (birth_year IS NULL OR (birth_year >= 1900 AND birth_year <= 2200)),
  CHECK (birth_date IS NULL OR length(birth_date) = 10)
)''');
  final columns = DatabaseSchema.userColumns.join(', ');
  await db.execute(
    'INSERT INTO users_v2_migration ($columns) SELECT $columns FROM users',
  );
  await db.execute('DROP TABLE users');
  await db.execute('ALTER TABLE users_v2_migration RENAME TO users');
  await db.execute(
    'CREATE INDEX idx_users_full_name ON users(full_name COLLATE NOCASE)',
  );
  await db.execute('CREATE INDEX idx_users_birth_date ON users(birth_date)');
  await db.execute('CREATE INDEX idx_users_birth_year ON users(birth_year)');
  await db.execute('CREATE INDEX idx_users_role ON users(role)');
  await db.execute('PRAGMA foreign_key_check');
}
