import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../models/user.dart';
import 'base_repository.dart';

/// Repository typed untuk tabel `users`.
class UserRepository extends BaseRepository {
  UserRepository(super.database);

  static const int maxSearchResults = 50;

  Future<User?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.usersTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return User.fromMap(rows.first);
  }

  Future<User> requireById(String id) async {
    final user = await findById(id);
    if (user == null) {
      throw StateError('Pengguna tidak ditemukan: $id');
    }
    return user;
  }

  Future<List<User>> findAll() async {
    final db = await this.db;
    final rows = await db.query(DatabaseSchema.usersTable, orderBy: 'id ASC');
    return rows.map(User.fromMap).toList(growable: false);
  }

  Future<List<User>> findByRole(UserRole role) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.usersTable,
      where: 'role = ?',
      whereArgs: <Object?>[role.dbValue],
      orderBy: 'is_demo DESC, id ASC',
    );
    return rows.map(User.fromMap).toList(growable: false);
  }

  Future<void> insert(User user) async {
    final db = await this.db;
    await db.insert(
      DatabaseSchema.usersTable,
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Memperbarui kolom profil yang boleh diubah.
  ///
  /// Role, status demo, token sidik jari, dan waktu pembuatan tidak ikut
  /// diubah sehingga role tidak dapat dieskalasi lewat update profil.
  Future<void> updateProfile(User user) async {
    final db = await this.db;
    final updated = await db.update(
      DatabaseSchema.usersTable,
      <String, Object?>{
        'full_name': user.fullName,
        'birth_date': user.toMap()['birth_date'],
        'birth_year': user.birthYear,
        'gender': user.gender?.dbValue,
        'blood_type': user.bloodType?.dbValue,
        'allergies': user.allergies,
        'municipality': user.municipality,
        'postu': user.postu,
        'suco': user.suco,
        'aldeia': user.aldeia,
        'phone': user.phone,
        'updated_at': user.toMap()['updated_at'],
      },
      where: 'id = ?',
      whereArgs: <Object?>[user.id],
    );
    if (updated == 0) {
      throw StateError('Pengguna tidak ditemukan: ${user.id}');
    }
  }

  Future<void> deleteById(String id) async {
    final db = await this.db;
    await db.delete(
      DatabaseSchema.usersTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// Pencarian pasien parsial berdasarkan nama dengan filter tanggal atau
  /// tahun lahir.
  ///
  /// Seluruh nilai diikat melalui parameter; wildcard `%`, `_`, dan `\` pada
  /// input pengguna di-escape agar pencarian bersifat literal. Filter
  /// [birthDate] mencocokkan `birth_date` secara persis, sedangkan
  /// [birthYear] mencocokkan `birth_year` atau tahun pada `birth_date`.
  Future<List<User>> searchPatients({
    String query = '',
    int? birthYear,
    DateTime? birthDate,
  }) async {
    final db = await this.db;
    final escaped = _escapeLike(query.trim());
    final pattern = '%$escaped%';
    final conditions = <String>[
      'role = ?',
      "full_name COLLATE NOCASE LIKE ? ESCAPE '\\'",
    ];
    final args = <Object?>[UserRole.patient.dbValue, pattern];
    if (birthDate != null) {
      conditions.add('birth_date = ?');
      args.add(DateCodec.formatDateOnly(birthDate));
    }
    if (birthYear != null) {
      conditions.add(
        '(birth_year = ? OR (birth_date IS NOT NULL AND '
        'CAST(substr(birth_date, 1, 4) AS INTEGER) = ?))',
      );
      args.addAll(<Object?>[birthYear, birthYear]);
    }
    final rows = await db.query(
      DatabaseSchema.usersTable,
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'full_name COLLATE NOCASE ASC',
      limit: maxSearchResults,
    );
    return rows.map(User.fromMap).toList(growable: false);
  }

  /// Mencari akun demo berdasarkan token sidik jari dummy.
  ///
  /// Token ini hanya penanda simulasi, bukan data biometrik mentah.
  Future<User?> findByFingerprintToken(String token) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.usersTable,
      where: 'fingerprint_token = ? AND is_demo = 1',
      whereArgs: <Object?>[token],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return User.fromMap(rows.first);
  }

  Future<User?> findPatientById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.usersTable,
      where: 'id = ? AND role = ?',
      whereArgs: <Object?>[id, UserRole.patient.dbValue],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return User.fromMap(rows.first);
  }

  static String _escapeLike(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}
