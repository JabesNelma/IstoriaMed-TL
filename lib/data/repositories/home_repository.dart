import '../models/enums.dart';
import '../models/home_summary.dart';
import '../models/medical_record.dart';
import '../models/notification.dart';
import '../models/prescription.dart';
import 'base_repository.dart';
import 'medical_record_repository.dart';
import 'notification_repository.dart';
import 'prescription_repository.dart';

/// Repository read-only untuk ringkasan Beranda pasien aktif.
///
/// Tidak ada SQL di layer widget: seluruh penggabungan resep aktif, status
/// reminder hari ini, dan jadwal kontrol dilakukan di sini untuk satu
/// `patientId` tertentu.
class HomeRepository extends BaseRepository {
  HomeRepository(super.database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Memuat ringkasan Beranda untuk [patientId].
  ///
  /// [now] dapat disuntikkan pada test; waktu selalu dikonversi ke zona waktu
  /// lokal perangkat untuk pembandingan hari.
  Future<HomeSummary> loadSummaryForPatient(
    String patientId, {
    DateTime? now,
  }) async {
    final localNow = (now ?? _clock()).toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final tomorrow = DateTime(localNow.year, localNow.month, localNow.day + 1);

    final prescriptions = await PrescriptionRepository(
      database,
    ).listByPatient(patientId);
    final notifications = await NotificationRepository(database)
        .listByUserScheduledBetween(
          patientId,
          startUtc: today.toUtc(),
          endUtc: tomorrow.toUtc(),
        );
    final records = await MedicalRecordRepository(
      database,
    ).listByPatient(patientId);

    final doses = _buildMedicationDoses(
      prescriptions: prescriptions,
      notifications: notifications,
      today: today,
    );

    return HomeSummary(
      medicationDoses: doses.pending,
      hasScheduledDosesToday: doses.hasScheduledToday,
      nextCheckup: _findNextCheckup(records, today),
    );
  }

  _MedicationSchedule _buildMedicationDoses({
    required List<Prescription> prescriptions,
    required List<Notification> notifications,
    required DateTime today,
  }) {
    final completedKeys = <String>{};
    for (final notification in notifications) {
      if (notification.type != NotificationType.medication ||
          !notification.isCompleted ||
          notification.prescriptionId == null) {
        continue;
      }
      final local = notification.scheduledTime.toLocal();
      if (!_isSameDate(local, today)) {
        continue;
      }
      completedKeys.add(_doseKey(notification.prescriptionId!, local));
    }

    final pending = <MedicationDose>[];
    var hasScheduledToday = false;

    for (final prescription in prescriptions) {
      if (!_isPrescriptionActiveOn(prescription, today)) {
        continue;
      }
      final times = prescription.reminderTimes;
      if (times == null || times.isEmpty) {
        continue;
      }
      for (final time in times) {
        final parts = time.split(':');
        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);
        final scheduledLocal = DateTime(
          today.year,
          today.month,
          today.day,
          hour,
          minute,
        );
        hasScheduledToday = true;
        final key = _doseKey(prescription.id, scheduledLocal);
        if (completedKeys.contains(key)) {
          continue;
        }
        pending.add(
          MedicationDose(
            prescriptionId: prescription.id,
            medicineName: prescription.medicineName,
            dosage: prescription.dosage,
            scheduledLocal: scheduledLocal,
          ),
        );
      }
    }

    pending.sort((a, b) {
      final byTime = a.minutesOfDay.compareTo(b.minutesOfDay);
      if (byTime != 0) {
        return byTime;
      }
      final byMedicine = a.medicineName.compareTo(b.medicineName);
      if (byMedicine != 0) {
        return byMedicine;
      }
      return a.prescriptionId.compareTo(b.prescriptionId);
    });

    return _MedicationSchedule(
      pending: List<MedicationDose>.unmodifiable(pending),
      hasScheduledToday: hasScheduledToday,
    );
  }

  UpcomingCheckup? _findNextCheckup(
    List<MedicalRecord> records,
    DateTime today,
  ) {
    final candidates = <MedicalRecord>[];
    for (final record in records) {
      final nextCheckup = record.nextCheckupDate;
      if (nextCheckup == null) {
        continue;
      }
      final date = DateTime(
        nextCheckup.year,
        nextCheckup.month,
        nextCheckup.day,
      );
      if (!date.isBefore(today)) {
        candidates.add(record);
      }
    }
    if (candidates.isEmpty) {
      return null;
    }
    candidates.sort((a, b) {
      final dateA = a.nextCheckupDate!;
      final dateB = b.nextCheckupDate!;
      final byDate = dateA.compareTo(dateB);
      if (byDate != 0) {
        return byDate;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    final selected = candidates.first;
    final selectedDate = selected.nextCheckupDate!;
    return UpcomingCheckup(
      recordId: selected.id,
      date: DateTime(selectedDate.year, selectedDate.month, selectedDate.day),
      facilityName: selected.facilityName,
    );
  }

  static bool _isPrescriptionActiveOn(Prescription prescription, DateTime day) {
    final start = DateTime(
      prescription.startDate.year,
      prescription.startDate.month,
      prescription.startDate.day,
    );
    final endExclusive = DateTime(
      start.year,
      start.month,
      start.day + prescription.durationDays,
    );
    return !day.isBefore(start) && day.isBefore(endExclusive);
  }

  static bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String _doseKey(String prescriptionId, DateTime local) {
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$prescriptionId|${local.year}-${local.month}-${local.day}|$hour:$minute';
  }
}

class _MedicationSchedule {
  const _MedicationSchedule({
    required this.pending,
    required this.hasScheduledToday,
  });

  final List<MedicationDose> pending;
  final bool hasScheduledToday;
}
