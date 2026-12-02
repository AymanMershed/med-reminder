import 'dart:async';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../data/models/dose_log_model.dart';
import '../data/repositories/dose_log_repository.dart';
import '../services/alarm_service.dart';
import '../services/medicine_service.dart';
import 'history_controller.dart';
import 'home_controller.dart';
import 'medicine_controller.dart';
import 'schedule_controller.dart';

/// Handles incoming alarm events from native Android and coordinates
/// full-screen alarm presentation & UI state synchronization.
class NotificationController extends GetxController {
  final AlarmService _alarmService = Get.find<AlarmService>();
  final DoseLogRepository _doseLogRepo = DoseLogRepository();

  StreamSubscription<Map<String, dynamic>>? _sub;
  final Rxn<DoseLogModel> activeAlarmDose = Rxn<DoseLogModel>();

  @override
  void onInit() {
    super.onInit();
    _sub = _alarmService.alarmEvents.listen(_handleNativeEvent);
  }

  Future<void> checkLaunchAlarm() async {
    final payload = await _alarmService.getLaunchAlarmPayload();
    if (payload != null) {
      await _openAlarmFromPayload(payload);
    }
  }

  Future<void> _handleNativeEvent(Map<String, dynamic> event) async {
    final type = event['type'] as String?;
    if (type == 'alarm_fired' || type == 'open_alarm') {
      await _openAlarmFromPayload(event);
      refreshAllControllers();
    } else if (type == 'dose_taken' || type == 'dose_snoozed') {
      if (Get.currentRoute == AppRoutes.alarm &&
          activeAlarmDose.value?.id == event['doseLogId']) {
        Get.back();
      }
      refreshAllControllers();
    }
  }

  Future<void> _openAlarmFromPayload(Map<String, dynamic> payload) async {
    final doseLogId = payload['doseLogId'] as int?;
    if (doseLogId == null) return;

    final dose = await _doseLogRepo.getById(doseLogId);
    if (dose == null || dose.status == DoseStatus.taken) return;

    activeAlarmDose.value = dose;
    if (Get.currentRoute != AppRoutes.alarm) {
      Get.toNamed(AppRoutes.alarm, arguments: dose);
    }
  }

  Future<void> confirmActiveDoseTaken(DoseLogModel dose) async {
    await Get.find<MedicineService>().confirmDoseTaken(dose);
    activeAlarmDose.value = null;
    refreshAllControllers();
    if (Get.currentRoute == AppRoutes.alarm) {
      Get.back();
    }
    Get.snackbar('app_name'.tr, 'dose_taken_success'.tr);
  }

  Future<void> snoozeActiveDose(DoseLogModel dose, {int? minutes}) async {
    await Get.find<MedicineService>().snoozeDose(dose, minutes: minutes);
    activeAlarmDose.value = null;
    refreshAllControllers();
    if (Get.currentRoute == AppRoutes.alarm) {
      Get.back();
    }
    Get.snackbar(
      'app_name'.tr,
      'dose_snoozed_success'.trParams({'min': '${minutes ?? 5}'}),
    );
  }

  void refreshAllControllers() {
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().loadDashboard();
    }
    if (Get.isRegistered<MedicineController>()) {
      Get.find<MedicineController>().loadMedicines();
    }
    if (Get.isRegistered<ScheduleController>()) {
      Get.find<ScheduleController>().loadDoses();
    }
    if (Get.isRegistered<HistoryController>()) {
      Get.find<HistoryController>().loadHistory();
    }
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
