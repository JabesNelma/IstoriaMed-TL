import '../../data/models/enums.dart';

/// Label tampilan Notifikasi dalam Bahasa Indonesia (sebelum i18n v0.0.17).
abstract final class NotificationsLabels {
  static String type(NotificationType type) {
    return switch (type) {
      NotificationType.medication => 'Pengingat Obat',
      NotificationType.checkup => 'Pengingat Kontrol',
    };
  }

  static String date(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  static String time(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String dateTime(DateTime value) {
    return '${date(value)} • ${time(value)}';
  }

  static String status(bool isCompleted) {
    return isCompleted ? 'Selesai' : 'Belum selesai';
  }

  static String completedAt(DateTime? value) {
    if (value == null) {
      return 'Selesai';
    }
    return 'Selesai pada ${dateTime(value)}';
  }
}
