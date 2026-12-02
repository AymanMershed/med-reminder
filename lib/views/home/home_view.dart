import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../app/routes/app_routes.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../data/models/dose_log_model.dart';
import '../../utils/date_time_utils.dart';
import '../../widgets/cards/dose_card.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state_widget.dart';

/// Home Dashboard displaying greeting, today's summary, next dose, and today's schedule.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateTimeUtils.getGreetingKey(DateTime.now()).tr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              DateTimeUtils.formatFullDate(DateTime.now()),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'statistics'.tr,
            onPressed: () => Get.toNamed(AppRoutes.statistics),
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.medicineForm),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text('add_medicine'.tr),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!controller.hasMedicines.value) {
          return EmptyStateWidget(
            icon: Icons.medication_rounded,
            title: 'no_medicines_title'.tr,
            description: 'no_medicines_desc'.tr,
            actionLabel: 'add_first_medicine'.tr,
            onAction: () => Get.toNamed(AppRoutes.medicineForm),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.loadDashboard,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              // Low-stock banner if any
              if (controller.lowStockMedicines.isNotEmpty) ...[
                _LowStockBanner(
                  medicineName: controller.lowStockMedicines.first.name,
                  qty: controller.lowStockMedicines.first.stockQuantity,
                  unit: controller.lowStockMedicines.first.dosageUnit,
                  onTap: () => Get.toNamed(
                    AppRoutes.medicineDetail,
                    arguments: controller.lowStockMedicines.first.id,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Today's Summary Grid
              Text(
                'today_summary'.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _SummaryTile(
                      label: 'scheduled_doses'.tr,
                      value: controller.totalCount.value,
                      color: primary,
                      icon: Icons.calendar_today_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(
                      label: 'taken_doses'.tr,
                      value: controller.takenCount.value,
                      color: AppColors.success,
                      icon: Icons.check_circle_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(
                      label: 'remaining_doses'.tr,
                      value: controller.remainingCount.value,
                      color: AppColors.warning,
                      icon: Icons.schedule_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(
                      label: 'late_doses'.tr,
                      value: controller.lateCount.value,
                      color: AppColors.danger,
                      icon: Icons.warning_amber_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Next Dose Card
              if (controller.nextDose.value != null) ...[
                Text(
                  'next_dose'.tr,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                _NextDoseCard(dose: controller.nextDose.value!),
                const SizedBox(height: 20),
              ],

              // Today's Schedule List
              Text(
                'today_schedule'.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (controller.todayDoses.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'no_doses_today'.tr,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                ...controller.todayDoses.map(
                  (dose) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DoseCard(
                      dose: dose,
                      onTap: () => Get.toNamed(
                        AppRoutes.medicineDetail,
                        arguments: dose.medicineId,
                      ),
                      onConfirmTaken: () => Get.find<NotificationController>()
                          .confirmActiveDoseTaken(dose),
                      onSnooze: () => Get.find<NotificationController>()
                          .snoozeActiveDose(dose),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.2 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _NextDoseCard extends StatelessWidget {
  final DoseLogModel dose;

  const _NextDoseCard({required this.dose});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final diff = dose.scheduledAt.difference(DateTime.now());
    final isAr = Get.locale?.languageCode == 'ar';

    String timeBadge;
    if (diff.inMinutes.abs() <= 1) {
      timeBadge = 'remaining_time_now'.tr;
    } else if (diff.isNegative) {
      timeBadge = 'remaining_time_late'.trParams({
        'time': DateTimeUtils.formatDurationShort(diff, isArabic: isAr),
      });
    } else {
      timeBadge = 'remaining_time_in'.trParams({
        'time': DateTimeUtils.formatDurationShort(diff, isArabic: isAr),
      });
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primary,
            primary.withValues(alpha: 0.85),
          ],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  dose.medicineForm.icon,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dose.medicineName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${dose.formattedDosage} • ${DateTimeUtils.formatTime(dose.scheduledAt)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  timeBadge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Get.find<NotificationController>()
                      .confirmActiveDoseTaken(dose),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primary,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text('alarm_taken_btn'.tr),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => Get.toNamed(
                  AppRoutes.medicineDetail,
                  arguments: dose.medicineId,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text('view_details'.tr),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LowStockBanner extends StatelessWidget {
  final String medicineName;
  final double qty;
  final String unit;
  final VoidCallback onTap;

  const _LowStockBanner({
    required this.medicineName,
    required this.qty,
    required this.unit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final qtyStr = qty == qty.roundToDouble() ? qty.toInt().toString() : '$qty';

    return AppCard(
      onTap: onTap,
      color: AppColors.warningSoft(isDark),
      borderSide: BorderSide(color: AppColors.warning.withValues(alpha: 0.4)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_rounded, color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'low_stock_alert'.tr,
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  'low_stock_desc'.trParams({
                    'name': medicineName,
                    'qty': qtyStr,
                    'unit': unit,
                  }),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.warning),
        ],
      ),
    );
  }
}
