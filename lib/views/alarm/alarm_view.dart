import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../controllers/notification_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../data/models/dose_log_model.dart';
import '../../utils/date_time_utils.dart';

/// Full-screen Alarm View shown when a medication dose is due.
/// Presents clear medicine details and Taken / Snooze 5-min actions.
class AlarmView extends StatelessWidget {
  const AlarmView({super.key});

  @override
  Widget build(BuildContext context) {
    final notifCtrl = Get.find<NotificationController>();
    final settingsCtrl = Get.find<SettingsController>();
    final DoseLogModel? argDose = Get.arguments as DoseLogModel?;
    final dose = argDose ?? notifCtrl.activeAlarmDose.value;

    if (dose == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final snoozeMin = settingsCtrl.snoozeMinutes.value;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft(isDark),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    dose.medicineForm.icon,
                    size: 56,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'alarm_title'.tr,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  dose.medicineName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Text(
                    dose.formattedDosage,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'alarm_scheduled_for'.trParams({
                    'time': DateTimeUtils.formatTime(dose.scheduledAt),
                  }),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (dose.snoozeCount > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'alarm_snoozed_count'.trParams({
                      'count': '${dose.snoozeCount}',
                    }),
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => notifCtrl.confirmActiveDoseTaken(dose),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 58),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_rounded, size: 24),
                  label: Text(
                    'alarm_taken_btn'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => notifCtrl.snoozeActiveDose(
                    dose,
                    minutes: snoozeMin,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warning,
                    side: const BorderSide(color: AppColors.warning, width: 1.5),
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.snooze_rounded),
                  label: Text(
                    'alarm_snooze_btn'.trParams({'min': '$snoozeMin'}),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
