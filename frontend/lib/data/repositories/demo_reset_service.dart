import '../database/app_database.dart';
import '../database/database_schema.dart';
import '../database/seed/demo_seeder.dart';

/// Mengembalikan database demo ke kondisi seed awal dalam satu transaksi.
///
/// Hanya dipanggil dari UI debug/demo setelah konfirmasi pengguna. Seluruh
/// data lokal (termasuk data yang dibuat pengguna dan preferensi akun/locale)
/// dihapus lalu seed akun staf demo dijalankan ulang.
class DemoResetService {
  DemoResetService(this.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase database;
  final DateTime Function() _clock;

  /// Urutan hapus mengikuti foreign key `RESTRICT`: anak lebih dulu.
  static const List<String> _deleteOrder = <String>[
    DatabaseSchema.notificationsTable,
    DatabaseSchema.prescriptionsTable,
    DatabaseSchema.medicalRecordsTable,
    DatabaseSchema.doctorSchedulesTable,
    DatabaseSchema.medicineStocksTable,
    DatabaseSchema.usersTable,
    DatabaseSchema.appSettingsTable,
  ];

  Future<void> resetToDemo() async {
    await database.transaction((txn) async {
      for (final table in _deleteOrder) {
        await txn.delete(table);
      }
      final seeded = await DemoSeeder.seedIfNeeded(txn, now: _clock());
      if (!seeded) {
        throw StateError('Seed demo gagal dijalankan ulang setelah reset.');
      }
    });
  }
}
