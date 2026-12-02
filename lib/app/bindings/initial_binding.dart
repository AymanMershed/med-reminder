import 'package:get/get.dart';
import '../../controllers/history_controller.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/medicine_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../controllers/schedule_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../services/alarm_service.dart';
import '../../services/audio_service.dart';
import '../../services/database_service.dart';
import '../../services/medicine_service.dart';
import '../../services/notification_service.dart';
import '../../services/permission_service.dart';
import '../../services/scheduler_service.dart';

/// Registers all core services and MVC controllers at startup.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(DatabaseService(), permanent: true);
    Get.put(AlarmService(), permanent: true);
    Get.put(AudioService(), permanent: true);
    Get.put(NotificationService(), permanent: true);
    Get.put(PermissionService(), permanent: true);
    Get.put(SchedulerService(), permanent: true);
    Get.put(MedicineService(), permanent: true);

    Get.put(SettingsController(), permanent: true);
    Get.put(NotificationController(), permanent: true);
    Get.lazyPut(() => HomeController(), fenix: true);
    Get.lazyPut(() => MedicineController(), fenix: true);
    Get.lazyPut(() => ScheduleController(), fenix: true);
    Get.lazyPut(() => HistoryController(), fenix: true);
  }
}
