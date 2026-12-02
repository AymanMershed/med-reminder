import 'package:get/get.dart';
import '../data/models/dose_log_model.dart';
import '../data/models/medicine_model.dart';
import '../data/repositories/dose_log_repository.dart';
import '../data/repositories/medicine_repository.dart';
import '../utils/date_time_utils.dart';

/// Controller for the Home Dashboard screen.
class HomeController extends GetxController {
  final MedicineRepository _medicineRepo = MedicineRepository();
  final DoseLogRepository _doseLogRepo = DoseLogRepository();

  final RxBool isLoading = true.obs;
  final RxBool hasMedicines = false.obs;
  final RxList<DoseLogModel> todayDoses = <DoseLogModel>[].obs;
  final RxList<MedicineModel> lowStockMedicines = <MedicineModel>[].obs;
  final Rxn<DoseLogModel> nextDose = Rxn<DoseLogModel>();

  final RxInt totalCount = 0.obs;
  final RxInt takenCount = 0.obs;
  final RxInt remainingCount = 0.obs;
  final RxInt lateCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    isLoading.value = true;
    try {
      final allMedicines = await _medicineRepo.getAll();
      hasMedicines.value = allMedicines.isNotEmpty;

      lowStockMedicines.value = await _medicineRepo.getLowStockMedicines();

      final now = DateTime.now();
      final start = DateTimeUtils.startOfDay(now);
      final end = DateTimeUtils.endOfDay(now);

      final doses = await _doseLogRepo.getByDateRange(start, end);
      todayDoses.value = doses;

      totalCount.value = doses.length;
      takenCount.value = doses.where((d) => d.status == DoseStatus.taken).length;
      remainingCount.value = doses.where((d) => d.isPending).length;
      lateCount.value = doses.where((d) => d.isLate).length;

      // Next dose: prefer due/snoozed or earliest upcoming pending dose
      final pending = doses.where((d) => d.isPending).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      nextDose.value = pending.isNotEmpty ? pending.first : null;
    } finally {
      isLoading.value = false;
    }
  }
}
