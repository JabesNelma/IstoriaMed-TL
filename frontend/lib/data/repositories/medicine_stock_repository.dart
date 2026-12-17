import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_codec.dart';
import '../../core/utils/id_generator.dart';
import '../database/database_schema.dart';
import '../models/enums.dart';
import '../models/medicine_stock.dart';
import '../sync/sync_outbox.dart';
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
      where: 'deleted_at IS NULL',
      orderBy: 'medicine_name COLLATE NOCASE ASC, id ASC',
    );
    return rows.map(MedicineStock.fromMap).toList(growable: false);
  }

  Future<MedicineStock?> findById(String id) async {
    final db = await this.db;
    final rows = await db.query(
      DatabaseSchema.medicineStocksTable,
      where: 'id = ? AND deleted_at IS NULL',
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
    final now = _clock().toUtc();
    final stock = MedicineStock(
      id: id ?? generateUuidV4(),
      medicineName: trimmedName,
      quantity: quantity,
      unit: trimmedUnit,
      minimumQuantity: minimumQuantity,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    await transaction((txn) async {
      final map = stock.toMap()
        ..['client_id'] = stock.id
        ..['sync_status'] = SyncStatus.pending.dbValue
        ..['updated_at'] = DateCodec.formatTimestamp(now);
      await txn.insert(
        DatabaseSchema.medicineStocksTable,
        map,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.medicineStocks,
        clientId: stock.id,
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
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
    final now = _clock().toUtc();
    final updated = stock.copyWith(
      medicineName: trimmedName,
      unit: trimmedUnit,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    await transaction((txn) async {
      final count = await txn.update(
        DatabaseSchema.medicineStocksTable,
        updated.toMap()
          ..remove('id')
          ..['client_id'] = updated.id
          ..['sync_status'] = SyncStatus.pending.dbValue
          ..['updated_at'] = DateCodec.formatTimestamp(now),
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[updated.id],
      );
      if (count == 0) {
        throw StateError('Stok obat tidak ditemukan: ${stock.id}');
      }
      await enqueueOutbox(
        txn,
        resource: SyncResources.medicineStocks,
        clientId: updated.id,
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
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
      final now = _clock().toUtc();
      final updated = current.copyWith(
        quantity: nextQuantity,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
      );
      await txn.update(
        DatabaseSchema.medicineStocksTable,
        <String, Object?>{
          'quantity': updated.quantity,
          'updated_at': updated.toMap()['updated_at'],
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      await enqueueOutbox(
        txn,
        resource: SyncResources.medicineStocks,
        clientId: id,
        updatedAt: now,
      );
      return updated;
    }).then((value) {
      database.notifyLocalWrite();
      return value;
    });
  }

  Future<void> deleteById(String id) async {
    final now = _clock().toUtc();
    final timestamp = DateCodec.formatTimestamp(now)!;
    await transaction((txn) async {
      final count = await txn.update(
        DatabaseSchema.medicineStocksTable,
        <String, Object?>{
          'deleted_at': timestamp,
          'updated_at': timestamp,
          'sync_status': SyncStatus.pending.dbValue,
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: <Object?>[id],
      );
      if (count == 0) return;
      await enqueueOutbox(
        txn,
        resource: SyncResources.medicineStocks,
        clientId: id,
        operation: 'delete',
        updatedAt: now,
      );
    });
    database.notifyLocalWrite();
  }
}
