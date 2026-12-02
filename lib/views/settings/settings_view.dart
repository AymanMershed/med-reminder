import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../app/constants/app_constants.dart';
import '../../app/routes/app_routes.dart';
import '../../controllers/settings_controller.dart';
import '../../services/audio_service.dart';
import '../../widgets/common/app_card.dart';

/// Settings screen for language, theme, alarm sound/vibration, backup, and permissions.
class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final audioService = Get.find<AudioService>();

    return Scaffold(
      appBar: AppBar(title: Text('settings_title'.tr)),
      body: Obx(() {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            _Header('appearance'.tr),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.language_rounded),
                    title: Text('language'.tr),
                    trailing: DropdownButton<String>(
                      value: controller.languageCode.value,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: 'ar', child: Text('lang_ar'.tr)),
                        DropdownMenuItem(value: 'en', child: Text('lang_en'.tr)),
                      ],
                      onChanged: (val) {
                        if (val != null) controller.setLanguage(val);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.brightness_6_rounded),
                    title: Text('theme_mode'.tr),
                    trailing: DropdownButton<String>(
                      value: controller.themeModeKey,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(
                            value: 'system', child: Text('theme_system'.tr)),
                        DropdownMenuItem(
                            value: 'light', child: Text('theme_light'.tr)),
                        DropdownMenuItem(
                            value: 'dark', child: Text('theme_dark'.tr)),
                      ],
                      onChanged: (val) {
                        if (val != null) controller.setThemeMode(val);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            _Header('alarm_settings'.tr),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.music_note_rounded),
                    title: Text('alarm_tone'.tr),
                    subtitle: Text('tone_${controller.alarmTone.value}'.tr),
                    trailing: TextButton.icon(
                      onPressed: () => controller
                          .toggleTestSound(controller.alarmTone.value),
                      icon: Icon(
                        audioService.isPlayingPreview.value
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        audioService.isPlayingPreview.value
                            ? 'stop_sound'.tr
                            : 'test_sound'.tr,
                      ),
                    ),
                    onTap: () => _pickAlarmTone(context),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.vibration_rounded),
                    title: Text('vibration'.tr),
                    value: controller.vibrationEnabled.value,
                    onChanged: controller.setVibrationEnabled,
                  ),
                  if (controller.vibrationEnabled.value) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.tune_rounded),
                      title: Text('vibration_intensity'.tr),
                      trailing: DropdownButton<String>(
                        value: controller.vibrationIntensity.value,
                        underline: const SizedBox.shrink(),
                        items: [
                          DropdownMenuItem(
                              value: 'light', child: Text('intensity_light'.tr)),
                          DropdownMenuItem(
                              value: 'medium',
                              child: Text('intensity_medium'.tr)),
                          DropdownMenuItem(
                              value: 'strong',
                              child: Text('intensity_strong'.tr)),
                        ],
                        onChanged: (val) {
                          if (val != null) controller.setVibrationIntensity(val);
                        },
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.snooze_rounded),
                    title: Text('snooze_duration'.tr),
                    trailing: DropdownButton<int>(
                      value: controller.snoozeMinutes.value,
                      underline: const SizedBox.shrink(),
                      items: const [3, 5, 10, 15]
                          .map((m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                    'minutes_value'.trParams({'min': '$m'})),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) controller.setSnoozeMinutes(val);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.fullscreen_rounded),
                    title: Text('full_screen_alarm'.tr),
                    value: controller.fullScreenAlarm.value,
                    onChanged: controller.setFullScreenAlarm,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.verified_user_rounded),
                    title: Text('permissions_status'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Get.toNamed(AppRoutes.permissions),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            _Header('data_management'.tr),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.upload_file_rounded),
                    title: Text('export_backup'.tr),
                    onTap: controller.isBackupBusy.value
                        ? null
                        : controller.exportBackup,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.download_rounded),
                    title: Text('import_backup'.tr),
                    onTap: controller.isBackupBusy.value
                        ? null
                        : controller.importBackup,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            _Header('about_app'.tr),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(
                  Icons.medication_rounded,
                  color: AppColors.primaryLight,
                ),
                title: Text('app_name'.tr),
                subtitle: Text('app_subtitle'.tr),
                trailing: Text(
                  '${'version'.tr} ${AppConstants.appVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  void _pickAlarmTone(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Text(
                'alarm_tone'.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...AppConstants.alarmTones.map((tone) {
                return Obx(() {
                  final selected = controller.alarmTone.value == tone;
                  return ListTile(
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.primaryLight : null,
                    ),
                    title: Text('tone_$tone'.tr),
                    onTap: () {
                      controller.setAlarmTone(tone);
                      Get.back();
                    },
                  );
                });
              }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  const _Header(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
