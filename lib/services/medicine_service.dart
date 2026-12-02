import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/constants/app_constants.dart';
import '../data/models/dose_log_model.dart';
import '../data/models/medicine_model.dart';
import '../data/models/schedule_model.dart';
import '../data/repositories/dose_log_repository.dart';
import '../data/repositories/medicine_repository.dart';
import '../data/repositories/schedule_repository.dart';
import 'alarm_service.dart';
import 'audio_service.dart';
import 'notification_service.dart';
import 'scheduler_service.dart';

/// High-level business service orchestrating medicine lifecycle,
/// dose confirmation, snoozing, and stock updates.
class MedicineService extends GetxService {
  final MedicineRepository _medicineRepo;
  final ScheduleRepository _scheduleRepo;
  final DoseLogRepository _doseLogRepo;
  final SchedulerService _schedulerService;
  final AlarmService _alarmService;
  final AudioService _audioService;
  final NotificationService _notificationService;

  MedicineService({
    MedicineRepository? medicineRepo,
    ScheduleRepository? scheduleRepo,
    DoseLogRepository? doseLogRepo,
    SchedulerService? schedulerService,
    AlarmService? alarmService,
    AudioService? audioService,
    NotificationService? notificationService,
  })  : _medicineRepo = medicineRepo ?? MedicineRepository(),
        _scheduleRepo = scheduleRepo ?? ScheduleRepository(),
        _doseLogRepo = doseLogRepo ?? DoseLogRepository(),
        _schedulerService = schedulerService ?? Get.find<SchedulerService>(),
        _alarmService = alarmService ?? Get.find<AlarmService>(),
        _audioService = audioService ?? Get.find<AudioService>(),
        _notificationService =
            notificationService ?? Get.find<NotificationService>();

  /// Creates or updates a medicine with its schedule and generates alarms.
  Future<int> saveMedicineWithSchedule({
    required MedicineModel medicine,
    required MedicineScheduleModel schedule,
  }) async {
    int medicineId;
    if (medicine.id == null) {
      medicineId = await _medicineRepo.insert(medicine);
    } else {
      medicineId = medicine.id!;
      await _medicineRepo.update(medicine);
      await _schedulerService.cancelFutureForMedicine(medicineId);
    }

    final savedMedicine = medicine.copyWith(id: medicineId);
    final savedSchedule = schedule.copyWith(medicineId: medicineId);
    await _scheduleRepo.saveScheduleForMedicine(savedSchedule);

    if (savedMedicine.isActive) {
      await _schedulerService.generateAndScheduleForMedicine(
        savedMedicine,
        savedSchedule,
      );
    }

    return medicineId;
  }

  /// Toggles active state and updates scheduled alarms accordingly.
  Future<void> toggleMedicineActive(MedicineModel medicine) async {
    if (medicine.id == null) return;
    final nextActive = !medicine.isActive;
    await _medicineRepo.setActive(medicine.id!, nextActive);

    if (!nextActive) {
      await _schedulerService.cancelFutureForMedicine(medicine.id!);
    } else {
      final updated = medicine.copyWith(isActive: true);
      final schedule = await _scheduleRepo.getByMedicineId(medicine.id!);
      if (schedule != null) {
        await _schedulerService.generateAndScheduleForMedicine(
          updated,
          schedule,
        );
      }
    }
  }

  /// Deletes a medicine and cancels future alarms while keeping past DoseLogs.
  Future<void> deleteMedicine(int medicineId) async {
    await _schedulerService.cancelFutureForMedicine(medicineId);
    await _medicineRepo.delete(medicineId);
  }

  /// Confirms a dose as Taken:
  /// - Stops alarm audio & vibration
  /// - Cancels pending repeat alarms & notification
  /// - Marks DoseLog as Taken with actual timestamp
  /// - Decrements medicine stock & triggers low-stock alert if threshold reached
  Future<void> confirmDoseTaken(DoseLogModel dose) async {
    if (dose.id == null) return;
    final now = DateTime.now();

    await _audioService.stopAllAudio();
    await _alarmService.stopRingingAlarm(dose.id!);
    await _alarmService.cancelAlarm(dose.id!);

    await _doseLogRepo.markTaken(dose.id!, now);
    await _medicineRepo.decrementStock(dose.medicineId, dose.dosageAmount);

    final med = await _medicineRepo.getById(dose.medicineId);
    if (med != null && med.stockQuantity <= med.stockThreshold) {
      await _notificationService.showLowStockNotification(
        medicineId: med.id!,
        medicineName: med.name,
        remainingQty: med.stockQuantity,
        unit: med.dosageUnit,
      );
    }
  }

  /// Snoozes a dose for [minutes] (defaults to user preference / 5 min):
  /// - Stops current alarm sound & vibration
  /// - Updates DoseLog to Snoozed & increments snooze_count
  /// - Schedules next exact alarm without marking Taken or deducting stock
  Future<void> snoozeDose(DoseLogModel dose, {int? minutes}) async {
    if (dose.id == null) return;

    int snoozeMin = minutes ?? AppConstants.defaultSnoozeMinutes;
    if (minutes == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        snoozeMin = prefs.getInt(AppConstants.prefSnoozeMinutes) ??
            AppConstants.defaultSnoozeMinutes;
      } catch (_) {}
    }

    final nextAlarmAt = DateTime.now().add(Duration(minutes: snoozeMin));

    await _audioService.stopAllAudio();
    await _alarmService.stopRingingAlarm(dose.id!);
    await _doseLogRepo.markSnoozed(dose.id!, nextAlarmAt);

    await _alarmService.scheduleExactAlarm(
      doseLogId: dose.id!,
      medicineId: dose.medicineId,
      medicineName: dose.medicineName,
      dosageLabel: dose.formattedDosage,
      triggerAt: nextAlarmAt,
      scheduledAt: dose.scheduledAt,
      snoozeMinutes: snoozeMin,
    );
  }
}
