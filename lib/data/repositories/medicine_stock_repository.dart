import 'package:sqflite/sqflite.dart';

import '../../core/utils/id_generator.dart';
import '../database/database_schema.dart';
import '../models/medicine_stock.dart';
import 'base_repository.dart';

/// Repository CRUD untuk tabel `medicine_stocks`.
class MedicineStockRepository extends BaseRepository {
  MedicineStockRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<List<MedicineStock>> listAll() async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.medicineStocksTable,
      orderBy: 'medicine_name COLLATE NOCASE ASC, id ASC',
    );
    return rows.map(MedicineStock.fromMap).toList(growable: false);
  }

  Future<MedicineStock?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.medicineStocksTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return MedicineStock.fromMap(rows.first);
  }

  Future<MedicineStock> requireById(String id) async {
    final stock = await findById(id);
    if (stock == null) {
      throw StateError('Stok obat tidak ditemukan: $id');
    }
    return stock;
  }

  Future<MedicineStock> createStock({
    String? id,
    required String medicineName,
    required int quantity,
    required String unit,
    required int minimumQuantity,
  }) async {
    final trimmedName = medicineName.trim();
    final trimmedUnit = unit.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(
        medicineName,
        'medicineName',
        'Nama obat wajib diisi',
      );
    }
    if (trimmedUnit.isEmpty) {
      throw ArgumentError.value(unit, 'unit', 'Satuan wajib diisi');
    }
    final stock = MedicineStock(
      id: id ?? generateUuidV4(),
      medicineName: trimmedName,
      quantity: quantity,
      unit: trimmedUnit,
      minimumQuantity: minimumQuantity,
      updatedAt: _clock().toUtc(),
    );
    final db = await this.db;
    await db.insert(
      DatabaseSchema.medicineStocksTable,
      stock.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return stock;
  }

  Future<MedicineStock> updateStock(MedicineStock stock) async {
    final trimmedName = stock.medicineName.trim();
    final trimmedUnit = stock.unit.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(
        stock.medicineName,
        'medicineName',
        'Nama obat wajib diisi',
      );
    }
    if (trimmedUnit.isEmpty) {
      throw ArgumentError.value(stock.unit, 'unit', 'Satuan wajib diisi');
    }
    final updated = stock.copyWith(
      medicineName: trimmedName,
      unit: trimmedUnit,
      updatedAt: _clock().toUtc(),
    );
    final db = await this.db;
    final count = await db.update(
      DatabaseSchema.medicineStocksTable,
      updated.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: <Object?>[updated.id],
    );
    if (count == 0) {
      throw StateError('Stok obat tidak ditemukan: ${stock.id}');
    }
    return updated;
  }

  /// Menambah atau mengurangi stok sebesar [delta].
  ///
  /// Stok tidak boleh turun di bawah 0.
  Future<MedicineStock> adjustQuantity(String id, int delta) async {
    return transaction((txn) async {
      final rows = await txn.query(
        DatabaseSchema.medicineStocksTable,
        where: 'id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Stok obat tidak ditemukan: $id');
      }
      final current = MedicineStock.fromMap(rows.first);
      final nextQuantity = current.quantity + delta;
      if (nextQuantity < 0) {
        throw ArgumentError.value(
          delta,
          'delta',
          'Stok tidak mencukupi untuk dikurangi',
        );
      }
      final updated = current.copyWith(
        quantity: nextQuantity,
        updatedAt: _clock().toUtc(),
      );
      await txn.update(
        DatabaseSchema.medicineStocksTable,
        <String, Object?>{
          'quantity': updated.quantity,
          'updated_at': updated.toMap()['updated_at'],
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      return updated;
    });
  }

  Future<void> deleteById(String id) async {
    final db = await this.db;
    await db.delete(
      DatabaseSchema.medicineStocksTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
