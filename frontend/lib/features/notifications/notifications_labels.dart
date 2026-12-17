import '../../app/localization/l10n.dart';
import '../../core/utils/locale_date_formatter.dart';
import '../../data/models/enums.dart';

/// Label tampilan Notifikasi yang diformat sesuai locale aktif.
abstract final class NotificationsLabels {
  static String type(AppLocalizations l10n, NotificationType type) {
    return switch (type) {
      NotificationType.medication => l10n.notificationTypeMedication,
      NotificationType.checkup => l10n.notificationTypeCheckup,
    };
  }

  static String date(AppLocalizations l10n, DateTime value) {
    return LocaleDateFormatter.date(value, l10n.localeName);
  }

  static String time(DateTime value) => LocaleDateFormatter.time(value);

  static String dateTime(AppLocalizations l10n, DateTime value) {
    final local = value.toLocal();
    return '${date(l10n, local)} • ${time(local)}';
  }

  static String status(AppLocalizations l10n, bool isCompleted) {
    return isCompleted
        ? l10n.notificationStatusCompleted
        : l10n.notificationStatusPending;
  }

  static String completedAt(AppLocalizations l10n, DateTime? value) {
    if (value == null) {
      return l10n.notificationStatusCompleted;
    }
    return l10n.notificationCompletedAt(dateTime(l10n, value));
  }
}
