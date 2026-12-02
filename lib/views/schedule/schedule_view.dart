import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../app/constants/app_colors.dart';
import '../../controllers/notification_controller.dart';
import '../../controllers/schedule_controller.dart';
import '../../data/models/dose_log_model.dart';
import '../../utils/date_time_utils.dart';
import '../../widgets/cards/dose_card.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/status_badge.dart';

/// Schedule screen with Daily, Weekly, and Monthly views + dose detail sheet.
class ScheduleView extends GetView<ScheduleController> {
  const ScheduleView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: Text('schedule_title'.tr),
        actions: [
          IconButton(
            icon: const Icon(Icons.today_rounded),
            onPressed: () => controller.selectDate(DateTime.now()),
          ),
        ],
      ),
      body: Column(
        children: [
          // View Mode Selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Obx(() {
              return SegmentedButton<ScheduleViewMode>(
                segments: [
                  ButtonSegment(
                    value: ScheduleViewMode.daily,
                    label: Text('view_daily'.tr),
                  ),
                  ButtonSegment(
                    value: ScheduleViewMode.weekly,
                    label: Text('view_weekly'.tr),
                  ),
                  ButtonSegment(
                    value: ScheduleViewMode.monthly,
                    label: Text('view_monthly'.tr),
                  ),
                ],
                selected: {controller.viewMode.value},
                onSelectionChanged: (set) =>
                    controller.setViewMode(set.first),
              );
            }),
          ),

          // Calendar Strip / Month Grid
          Obx(() {
            if (controller.viewMode.value == ScheduleViewMode.monthly) {
              return _MonthlyCalendar(controller: controller, primary: primary);
            }
            return _WeeklyStrip(controller: controller, primary: primary);
          }),

          const SizedBox(height: 8),

          // Day Doses List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.dayDoses.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.event_available_rounded,
                  title: 'no_doses_today'.tr,
                  description: DateTimeUtils.formatFullDate(
                    controller.selectedDate.value,
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: controller.loadDoses,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: controller.dayDoses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final dose = controller.dayDoses[index];
                    return DoseCard(
                      dose: dose,
                      onTap: () => _showDoseDetailSheet(context, dose),
                      onConfirmTaken: () => Get.find<NotificationController>()
                          .confirmActiveDoseTaken(dose),
                      onSnooze: () => Get.find<NotificationController>()
                          .snoozeActiveDose(dose),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showDoseDetailSheet(BuildContext context, DoseLogModel dose) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dose.medicineName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StatusBadge(status: dose.status),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${'dosage'.tr.replaceAll('*', '').trim()}: ${dose.formattedDosage}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 6),
              Text(
                '${'scheduled_at'.tr}: ${DateTimeUtils.formatDateTime(dose.scheduledAt)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (dose.takenAt != null) ...[
                const SizedBox(height: 6),
                Text(
                  '${'taken_at'.tr}: ${DateTimeUtils.formatDateTime(dose.takenAt!)}',
                  style: const TextStyle(color: AppColors.success),
                ),
              ],
              if (dose.isPending) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Get.back();
                          Get.find<NotificationController>()
                              .snoozeActiveDose(dose);
                        },
                        icon: const Icon(Icons.snooze_rounded),
                        label: Text('snooze_dose'.tr),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Get.back();
                          Get.find<NotificationController>()
                              .confirmActiveDoseTaken(dose);
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: Text('mark_as_taken'.tr),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _WeeklyStrip extends StatelessWidget {
  final ScheduleController controller;
  final Color primary;

  const _WeeklyStrip({required this.controller, required this.primary});

  @override
  Widget build(BuildContext context) {
    final selected = controller.selectedDate.value;
    final weekStart = selected.subtract(Duration(days: selected.weekday - 1));
    final locale = Get.locale?.languageCode ?? 'ar';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: List.generate(7, (i) {
          final day = weekStart.add(Duration(days: i));
          final isSelected =
              DateTimeUtils.dateKey(day) == DateTimeUtils.dateKey(selected);
          final hasDoses = controller
                  .rangeDosesByDay[DateTimeUtils.dateKey(day)]?.isNotEmpty ??
              false;

          return Expanded(
            child: GestureDetector(
              onTap: () => controller.selectDate(day),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? primary : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? primary
                        : Theme.of(context).dividerColor,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormat('E', locale).format(day),
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.9)
                            : Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hasDoses
                            ? (isSelected ? Colors.white : primary)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MonthlyCalendar extends StatelessWidget {
  final ScheduleController controller;
  final Color primary;

  const _MonthlyCalendar({required this.controller, required this.primary});

  @override
  Widget build(BuildContext context) {
    final month = controller.focusedMonth.value;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekdayOffset = DateTime(month.year, month.month, 1).weekday - 1;
    final selectedKey = DateTimeUtils.dateKey(controller.selectedDate.value);
    final locale = Get.locale?.languageCode ?? 'ar';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => controller.changeMonth(-1),
                ),
                Text(
                  DateFormat('MMMM yyyy', locale).format(month),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => controller.changeMonth(1),
                ),
              ],
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: firstWeekdayOffset + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemBuilder: (context, index) {
                if (index < firstWeekdayOffset) return const SizedBox.shrink();
                final dayNum = index - firstWeekdayOffset + 1;
                final day = DateTime(month.year, month.month, dayNum);
                final key = DateTimeUtils.dateKey(day);
                final isSelected = key == selectedKey;
                final hasDoses =
                    controller.rangeDosesByDay[key]?.isNotEmpty ?? false;

                return GestureDetector(
                  onTap: () => controller.selectDate(day),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : null,
                          ),
                        ),
                        if (hasDoses)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? Colors.white : primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
