import '../../core/utils/date_codec.dart';
import 'enums.dart';
import 'mapping_helpers.dart';

/// Model typed untuk baris tabel `medicine_stocks`.
class MedicineStock {
  MedicineStock({
    required this.id,
    required this.medicineName,
    required this.quantity,
    required this.unit,
    required this.minimumQuantity,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  }) {
    if (quantity < 0) {
      throw ArgumentError.value(
        quantity,
        'quantity',
        'Stok tidak boleh negatif',
      );
    }
    if (minimumQuantity < 0) {
      throw ArgumentError.value(
        minimumQuantity,
        'minimumQuantity',
        'Batas minimum tidak boleh negatif',
      );
    }
  }

  final String id;
  final String medicineName;
  final int quantity;
  final String unit;
  final int minimumQuantity;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  /// Indikator stok menipis: jumlah tersedia mencapai atau di bawah batas
  /// minimum.
  bool get isLowStock => quantity <= minimumQuantity;

  factory MedicineStock.fromMap(Map<String, Object?> row) {
    return MedicineStock(
      id: requireString(row, 'id'),
      medicineName: requireString(row, 'medicine_name'),
      quantity: requireInt(row, 'quantity'),
      unit: requireString(row, 'unit'),
      minimumQuantity: requireInt(row, 'minimum_quantity'),
      updatedAt: DateCodec.parseTimestamp(requireString(row, 'updated_at'))!,
      syncStatus: SyncStatus.parse(optionalString(row, 'sync_status')),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'medicine_name': medicineName,
      'quantity': quantity,
      'unit': unit,
      'minimum_quantity': minimumQuantity,
      'updated_at': DateCodec.formatTimestamp(updatedAt),
    };
  }

  MedicineStock copyWith({
    String? medicineName,
    int? quantity,
    String? unit,
    int? minimumQuantity,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return MedicineStock(
      id: id,
      medicineName: medicineName ?? this.medicineName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      minimumQuantity: minimumQuantity ?? this.minimumQuantity,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
