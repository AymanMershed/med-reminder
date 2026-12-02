import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/constants/app_constants.dart';
import '../data/models/dose_log_model.dart';
import '../data/models/medicine_model.dart';
import '../data/models/schedule_model.dart';
import '../data/repositories/dose_log_repository.dart';
import '../data/repositories/medicine_repository.dart';
import '../data/repositories/schedule_repository.dart';
import '../utils/date_time_utils.dart';
import 'alarm_service.dart';

/// Generates dose occurrences from schedules without duplicates and
/// synchronizes exact native Android alarms via [AlarmService].
class SchedulerService extends GetxService {
  final MedicineRepository _medicineRepo;
  final ScheduleRepository _scheduleRepo;
  final DoseLogRepository _doseLogRepo;
  final AlarmService _alarmService;

  SchedulerService({
    MedicineRepository? medicineRepo,
    ScheduleRepository? scheduleRepo,
    DoseLogRepository? doseLogRepo,
    AlarmService? alarmService,
  })  : _medicineRepo = medicineRepo ?? MedicineRepository(),
        _scheduleRepo = scheduleRepo ?? ScheduleRepository(),
        _doseLogRepo = doseLogRepo ?? DoseLogRepository(),
        _alarmService = alarmService ?? Get.find<AlarmService>();

  Future<int> _getSnoozeMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(AppConstants.prefSnoozeMinutes) ??
          AppConstants.defaultSnoozeMinutes;
    } catch (_) {
      return AppConstants.defaultSnoozeMinutes;
    }
  }

  /// Generates upcoming DoseLogs for [medicine] & [schedule] for the next
  /// [horizonDays] and schedules their native Android alarms.
  Future<List<DoseLogModel>> generateAndScheduleForMedicine(
    MedicineModel medicine,
    MedicineScheduleModel schedule, {
    int horizonDays = AppConstants.scheduleHorizonDays,
    DateTime? referenceNow,
  }) async {
    if (!medicine.isActive || medicine.id == null) return [];

    final now = referenceNow ?? DateTime.now();
    final occurrences = computeOccurrences(
      medicine: medicine,
      schedule: schedule,
      from: now,
      horizonDays: horizonDays,
    );

    final snoozeMin = await _getSnoozeMinutes();
    final createdLogs = <DoseLogModel>[];

    for (final occ in occurrences) {
      final log = DoseLogModel(
        medicineId: medicine.id!,
        medicineName: medicine.name,
        dosageAmount: occ.dosageAmount,
        dosageUnit: medicine.dosageUnit,
        medicineForm: medicine.form,
        scheduledAt: occ.scheduledAt,
        status: DoseStatus.scheduled,
      );

      final id = await _doseLogRepo.insertOrIgnore(log);
      if (id > 0) {
        final saved = await _doseLogRepo.getById(id);
        if (saved != null && saved.isPending) {
          createdLogs.add(saved);
          // Only schedule future or immediate alarms
          final triggerAt = saved.scheduledAt.isBefore(now)
              ? now.add(const Duration(seconds: 2))
              : saved.scheduledAt;

          await _alarmService.scheduleExactAlarm(
            doseLogId: saved.id!,
            medicineId: medicine.id!,
            medicineName: medicine.name,
            dosageLabel: saved.formattedDosage,
            triggerAt: triggerAt,
            scheduledAt: saved.scheduledAt,
            snoozeMinutes: snoozeMin,
          );
        }
      }
    }

    return createdLogs;
  }

  /// Pure computation of dose occurrences for unit-testability and reliability.
  List<({DateTime scheduledAt, double dosageAmount})> computeOccurrences({
    required MedicineModel medicine,
    required MedicineScheduleModel schedule,
    required DateTime from,
    int horizonDays = AppConstants.scheduleHorizonDays,
  }) {
    final results = <({DateTime scheduledAt, double dosageAmount})>[];
    if (schedule.times.isEmpty) return results;

    final startDay = DateTimeUtils.startOfDay(medicine.startDate);
    final endDay = medicine.endDate != null
        ? DateTimeUtils.endOfDay(medicine.endDate!)
        : null;
    final horizonEnd = DateTimeUtils.endOfDay(
      from.add(Duration(days: horizonDays)),
    );
    final effectiveEnd =
        (endDay != null && endDay.isBefore(horizonEnd)) ? endDay : horizonEnd;

    final minAllowedTime = from.subtract(const Duration(minutes: 1));

    if (schedule.scheduleType == ScheduleType.intervalHours) {
      final interval = (schedule.intervalHours ?? 8).clamp(1, 72);
      final firstTime = schedule.times.first;
      var cursor = DateTime(
        startDay.year,
        startDay.month,
        startDay.day,
        firstTime.hour,
        firstTime.minute,
      );

      // Fast-forward cursor close to `from` without losing alignment
      while (cursor.isBefore(minAllowedTime)) {
        cursor = cursor.add(Duration(hours: interval));
      }

      while (!cursor.isAfter(effectiveEnd)) {
        if (!cursor.isBefore(startDay)) {
          results.add((
            scheduledAt: cursor,
            dosageAmount: firstTime.dosageAmount,
          ));
        }
        cursor = cursor.add(Duration(hours: interval));
      }
      return results;
    }

    // Standard day-based schedules (once, twice, threeTimes, fourTimes, customCount, specificDays, customTimes)
    var dayCursor = DateTimeUtils.startOfDay(from);
    if (dayCursor.isBefore(startDay)) {
      dayCursor = startDay;
    }

    while (!dayCursor.isAfter(effectiveEnd)) {
      if (schedule.daysOfWeek.contains(dayCursor.weekday)) {
        for (final t in schedule.times) {
          final dt = DateTime(
            dayCursor.year,
            dayCursor.month,
            dayCursor.day,
            t.hour,
            t.minute,
          );
          if (!dt.isBefore(minAllowedTime) && !dt.isAfter(effectiveEnd)) {
            results.add((scheduledAt: dt, dosageAmount: t.dosageAmount));
          }
        }
      }
      dayCursor = dayCursor.add(const Duration(days: 1));
    }

    return results;
  }

  /// Cancels all future pending alarms for [medicineId] and deletes unconfirmed future scheduled logs.
  Future<void> cancelFutureForMedicine(int medicineId) async {
    final now = DateTime.now();
    final futureLogs = await _doseLogRepo.getFuturePendingForMedicine(
      medicineId,
      now.subtract(const Duration(days: 1)),
    );
    for (final log in futureLogs) {
      if (log.id != null) {
        await _alarmService.cancelAlarm(log.id!);
      }
    }
    await _doseLogRepo.deleteFutureScheduledForMedicine(medicineId, now);
  }

  /// Reconciles all active medicines on app launch / splash:
  /// 1. Marks previous days' unconfirmed non-active doses as missed.
  /// 2. Ensures upcoming horizon doses exist in SQLite without duplicates.
  /// 3. Reschedules all pending future alarms and active repeating reminders.
  Future<void> initializeAndReconcile() async {
    final now = DateTime.now();
    await _doseLogRepo.markPreviousDaysUnconfirmedAsMissed(
      DateTimeUtils.startOfDay(now),
    );

    final activeMedicines = await _medicineRepo.getAll(isActive: true);
    for (final med in activeMedicines) {
      if (med.id == null) continue;
      final schedule = await _scheduleRepo.getByMedicineId(med.id!);
      if (schedule != null) {
        await generateAndScheduleForMedicine(med, schedule, referenceNow: now);
      }
    }

    // Ensure any active repeating reminders (e.g. snoozed/due) are scheduled
    final snoozeMin = await _getSnoozeMinutes();
    final activeReminders = await _doseLogRepo.getActiveReminders();
    for (final rem in activeReminders) {
      final log = await _doseLogRepo.getById(rem.doseLogId);
      if (log != null && log.isPending) {
        final triggerAt = rem.nextAlarmAt.isBefore(now)
            ? now.add(const Duration(seconds: 3))
            : rem.nextAlarmAt;
        await _alarmService.scheduleExactAlarm(
          doseLogId: log.id!,
          medicineId: log.medicineId,
          medicineName: log.medicineName,
          dosageLabel: log.formattedDosage,
          triggerAt: triggerAt,
          scheduledAt: log.scheduledAt,
          snoozeMinutes: snoozeMin,
        );
      }
    }
  }
}
