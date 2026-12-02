import 'package:get/get.dart';
import '../data/models/medicine_model.dart';
import '../data/models/schedule_model.dart';
import '../data/repositories/medicine_repository.dart';
import '../data/repositories/schedule_repository.dart';
import '../services/medicine_service.dart';
import 'history_controller.dart';
import 'home_controller.dart';
import 'schedule_controller.dart';

enum MedicineFilter { all, active, inactive }

/// Controller for Medicines list, search, filter, and CRUD actions.
class MedicineController extends GetxController {
  final MedicineRepository _medicineRepo = MedicineRepository();
  final ScheduleRepository _scheduleRepo = ScheduleRepository();
  final MedicineService _medicineService = Get.find<MedicineService>();

  final RxBool isLoading = true.obs;
  final RxList<MedicineModel> medicines = <MedicineModel>[].obs;
  final RxString searchQuery = ''.obs;
  final Rx<MedicineFilter> filter = MedicineFilter.all.obs;

  @override
  void onInit() {
    super.onInit();
    loadMedicines();
  }

  Future<void> loadMedicines() async {
    isLoading.value = true;
    try {
      bool? activeFilter;
      if (filter.value == MedicineFilter.active) activeFilter = true;
      if (filter.value == MedicineFilter.inactive) activeFilter = false;

      medicines.value = await _medicineRepo.getAll(
        isActive: activeFilter,
        query: searchQuery.value,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
    loadMedicines();
  }

  void setFilter(MedicineFilter newFilter) {
    filter.value = newFilter;
    loadMedicines();
  }

  Future<MedicineScheduleModel?> getScheduleForMedicine(int medicineId) {
    return _scheduleRepo.getByMedicineId(medicineId);
  }

  Future<void> saveMedicine({
    required MedicineModel medicine,
    required MedicineScheduleModel schedule,
  }) async {
    await _medicineService.saveMedicineWithSchedule(
      medicine: medicine,
      schedule: schedule,
    );
    await loadMedicines();
    _notifyDependents();
  }

  Future<void> toggleActive(MedicineModel medicine) async {
    await _medicineService.toggleMedicineActive(medicine);
    await loadMedicines();
    _notifyDependents();
  }

  Future<void> deleteMedicine(int medicineId) async {
    await _medicineService.deleteMedicine(medicineId);
    await loadMedicines();
    _notifyDependents();
    Get.snackbar('app_name'.tr, 'medicine_deleted'.tr);
  }

  void _notifyDependents() {
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().loadDashboard();
    }
    if (Get.isRegistered<ScheduleController>()) {
      Get.find<ScheduleController>().loadDoses();
    }
    if (Get.isRegistered<HistoryController>()) {
      Get.find<HistoryController>().loadHistory();
    }
  }
}
