import 'package:get/get.dart';
import '../data/models/dose_log_model.dart';
import '../data/repositories/dose_log_repository.dart';
import '../utils/date_time_utils.dart';

enum ScheduleViewMode { daily, weekly, monthly }

/// Controller for the Schedule screen (daily, weekly, monthly views).
class ScheduleController extends GetxController {
  final DoseLogRepository _doseLogRepo = DoseLogRepository();

  final RxBool isLoading = true.obs;
  final Rx<ScheduleViewMode> viewMode = ScheduleViewMode.daily.obs;
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<DateTime> focusedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  ).obs;
  final RxList<DoseLogModel> dayDoses = <DoseLogModel>[].obs;
  final RxMap<String, List<DoseLogModel>> rangeDosesByDay =
      <String, List<DoseLogModel>>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadDoses();
  }

  void setViewMode(ScheduleViewMode mode) {
    viewMode.value = mode;
    loadDoses();
  }

  void selectDate(DateTime date) {
    selectedDate.value = date;
    focusedMonth.value = DateTime(date.year, date.month);
    loadDoses();
  }

  void changeMonth(int delta) {
    final next = DateTime(
      focusedMonth.value.year,
      focusedMonth.value.month + delta,
    );
    focusedMonth.value = next;
    loadDoses();
  }

  Future<void> loadDoses() async {
    isLoading.value = true;
    try {
      final date = selectedDate.value;
      final dayStart = DateTimeUtils.startOfDay(date);
      final dayEnd = DateTimeUtils.endOfDay(date);
      dayDoses.value = await _doseLogRepo.getByDateRange(dayStart, dayEnd);

      DateTime rangeStart;
      DateTime rangeEnd;
      if (viewMode.value == ScheduleViewMode.weekly) {
        final weekdayOffset = date.weekday - 1;
        rangeStart = DateTimeUtils.startOfDay(
          date.subtract(Duration(days: weekdayOffset)),
        );
        rangeEnd = DateTimeUtils.endOfDay(
          rangeStart.add(const Duration(days: 6)),
        );
      } else {
        rangeStart = DateTime(focusedMonth.value.year, focusedMonth.value.month, 1);
        rangeEnd = DateTimeUtils.endOfDay(
          DateTime(focusedMonth.value.year, focusedMonth.value.month + 1, 0),
        );
      }

      final allInRange = await _doseLogRepo.getByDateRange(rangeStart, rangeEnd);
      final grouped = <String, List<DoseLogModel>>{};
      for (final d in allInRange) {
        final key = DateTimeUtils.dateKey(d.scheduledAt);
        grouped.putIfAbsent(key, () => []).add(d);
      }
      rangeDosesByDay.value = grouped;
    } finally {
      isLoading.value = false;
    }
  }
}
