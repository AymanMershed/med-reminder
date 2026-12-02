import 'package:get/get.dart';
import '../data/models/dose_log_model.dart';
import '../data/models/medicine_model.dart';
import '../data/repositories/dose_log_repository.dart';
import '../data/repositories/medicine_repository.dart';
import '../utils/date_time_utils.dart';

enum HistoryRangeFilter { today, week, month, custom }

/// Controller for Dose History and Adherence Statistics.
class HistoryController extends GetxController {
  final DoseLogRepository _doseLogRepo = DoseLogRepository();
  final MedicineRepository _medicineRepo = MedicineRepository();

  final RxBool isLoading = true.obs;
  final RxList<DoseLogModel> historyLogs = <DoseLogModel>[].obs;
  final RxList<MedicineModel> allMedicines = <MedicineModel>[].obs;

  final Rx<HistoryRangeFilter> rangeFilter = HistoryRangeFilter.week.obs;
  final Rxn<DateTime> customStart = Rxn<DateTime>();
  final Rxn<DateTime> customEnd = Rxn<DateTime>();
  final RxnInt selectedMedicineId = RxnInt();
  final Rxn<DoseStatus> selectedStatus = Rxn<DoseStatus>();

  // Statistics observables
  final RxDouble dailyAdherence = 0.0.obs;
  final RxDouble weeklyAdherence = 0.0.obs;
  final RxDouble monthlyAdherence = 0.0.obs;
  final RxInt totalTaken = 0.obs;
  final RxInt totalLate = 0.obs;
  final RxInt totalMissed = 0.obs;
  final RxList<({String dateLabel, double rate})> last7DaysRates =
      <({String dateLabel, double rate})>[].obs;
  final RxList<({String name, double rate, int taken, int total})>
      consistentMedicines =
      <({String name, double rate, int taken, int total})>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadHistory();
  }

  void setRangeFilter(HistoryRangeFilter filter) {
    rangeFilter.value = filter;
    loadHistory();
  }

  void setCustomRange(DateTime start, DateTime end) {
    customStart.value = start;
    customEnd.value = end;
    rangeFilter.value = HistoryRangeFilter.custom;
    loadHistory();
  }

  void setMedicineFilter(int? medicineId) {
    selectedMedicineId.value = medicineId;
    loadHistory();
  }

  void setStatusFilter(DoseStatus? status) {
    selectedStatus.value = status;
    loadHistory();
  }

  Future<void> loadHistory() async {
    isLoading.value = true;
    try {
      allMedicines.value = await _medicineRepo.getAll();

      final now = DateTime.now();
      DateTime start;
      DateTime end = DateTimeUtils.endOfDay(now);

      switch (rangeFilter.value) {
        case HistoryRangeFilter.today:
          start = DateTimeUtils.startOfDay(now);
          break;
        case HistoryRangeFilter.week:
          start = DateTimeUtils.startOfDay(now.subtract(const Duration(days: 6)));
          break;
        case HistoryRangeFilter.month:
          start = DateTimeUtils.startOfDay(now.subtract(const Duration(days: 29)));
          break;
        case HistoryRangeFilter.custom:
          start = DateTimeUtils.startOfDay(
            customStart.value ?? now.subtract(const Duration(days: 6)),
          );
          end = DateTimeUtils.endOfDay(customEnd.value ?? now);
          break;
      }

      historyLogs.value = await _doseLogRepo.getHistory(
        start: start,
        end: end,
        medicineId: selectedMedicineId.value,
        status: selectedStatus.value,
      );

      await _computeStatistics(now);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _computeStatistics(DateTime now) async {
    final todayLogs = await _doseLogRepo.getByDateRange(
      DateTimeUtils.startOfDay(now),
      DateTimeUtils.endOfDay(now),
    );
    final weekLogs = await _doseLogRepo.getByDateRange(
      DateTimeUtils.startOfDay(now.subtract(const Duration(days: 6))),
      DateTimeUtils.endOfDay(now),
    );
    final monthLogs = await _doseLogRepo.getByDateRange(
      DateTimeUtils.startOfDay(now.subtract(const Duration(days: 29))),
      DateTimeUtils.endOfDay(now),
    );

    dailyAdherence.value = _calcRate(todayLogs);
    weeklyAdherence.value = _calcRate(weekLogs);
    monthlyAdherence.value = _calcRate(monthLogs);

    final pastMonthLogs =
        monthLogs.where((d) => !d.scheduledAt.isAfter(now)).toList();
    totalTaken.value =
        pastMonthLogs.where((d) => d.status == DoseStatus.taken).length;
    totalLate.value = pastMonthLogs
        .where((d) =>
            d.status == DoseStatus.taken &&
            d.takenAt != null &&
            d.takenAt!.isAfter(d.scheduledAt.add(const Duration(minutes: 15))))
        .length;
    totalMissed.value =
        pastMonthLogs.where((d) => d.status == DoseStatus.missed).length;

    // 7-day breakdown
    final chart = <({String dateLabel, double rate})>[];
    for (var i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final dayKey = DateTimeUtils.dateKey(day);
      final dayItems = weekLogs
          .where((d) => DateTimeUtils.dateKey(d.scheduledAt) == dayKey)
          .toList();
      chart.add((
        dateLabel: '${day.day}/${day.month}',
        rate: _calcRate(dayItems),
      ));
    }
    last7DaysRates.value = chart;

    // Most consistent medicines over last 30 days
    final byMed = <String, List<DoseLogModel>>{};
    for (final d in pastMonthLogs) {
      if (d.medicineName.isEmpty) continue;
      byMed.putIfAbsent(d.medicineName, () => []).add(d);
    }

    final ranked = byMed.entries.map((e) {
      final taken = e.value.where((d) => d.status == DoseStatus.taken).length;
      final total = e.value.length;
      final rate = total == 0 ? 0.0 : (taken / total) * 100;
      return (name: e.key, rate: rate, taken: taken, total: total);
    }).toList()
      ..sort((a, b) => b.rate.compareTo(a.rate));

    consistentMedicines.value = ranked.take(5).toList();
  }

  double _calcRate(List<DoseLogModel> logs) {
    final now = DateTime.now();
    final actionable = logs
        .where((d) => d.status == DoseStatus.taken || !d.scheduledAt.isAfter(now))
        .toList();
    if (actionable.isEmpty) return 0;
    final taken = actionable.where((d) => d.status == DoseStatus.taken).length;
    return (taken / actionable.length) * 100;
  }
}
