import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/constants/app_constants.dart';
import '../data/repositories/settings_repository.dart';
import '../services/alarm_service.dart';
import '../services/audio_service.dart';
import '../services/scheduler_service.dart';

/// Controller for application settings, theme, language, alarm preferences, and backups.
class SettingsController extends GetxController {
  final SettingsRepository _settingsRepo = SettingsRepository();
  final AlarmService _alarmService = Get.find<AlarmService>();
  final AudioService _audioService = Get.find<AudioService>();

  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  final RxString languageCode = 'ar'.obs;
  final RxInt snoozeMinutes = AppConstants.defaultSnoozeMinutes.obs;
  final RxString alarmTone = AppConstants.defaultAlarmTone.obs;
  final RxBool vibrationEnabled = true.obs;
  final RxString vibrationIntensity = AppConstants.defaultVibrationIntensity.obs;
  final RxBool fullScreenAlarm = true.obs;
  final RxBool isBackupBusy = false.obs;

  late SharedPreferences _prefs;

  Future<void> loadSettings() async {
    _prefs = await SharedPreferences.getInstance();

    final savedTheme = _prefs.getString(AppConstants.prefThemeMode) ?? 'system';
    themeMode.value = _parseThemeMode(savedTheme);

    final savedLang = _prefs.getString(AppConstants.prefLocale) ?? 'ar';
    languageCode.value = savedLang;

    snoozeMinutes.value =
        _prefs.getInt(AppConstants.prefSnoozeMinutes) ??
            AppConstants.defaultSnoozeMinutes;
    alarmTone.value =
        _prefs.getString(AppConstants.prefAlarmTone) ??
            AppConstants.defaultAlarmTone;
    vibrationEnabled.value =
        _prefs.getBool(AppConstants.prefVibrationEnabled) ?? true;
    vibrationIntensity.value =
        _prefs.getString(AppConstants.prefVibrationIntensity) ??
            AppConstants.defaultVibrationIntensity;
    fullScreenAlarm.value =
        _prefs.getBool(AppConstants.prefFullScreenAlarm) ?? true;

    await _syncToNative();
  }

  ThemeMode _parseThemeMode(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String get themeModeKey {
    switch (themeMode.value) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Future<void> setThemeMode(String mode) async {
    themeMode.value = _parseThemeMode(mode);
    await _prefs.setString(AppConstants.prefThemeMode, mode);
    Get.changeThemeMode(themeMode.value);
  }

  Future<void> setLanguage(String code) async {
    languageCode.value = code;
    await _prefs.setString(AppConstants.prefLocale, code);
    Get.updateLocale(Locale(code));
    await _syncToNative();
  }

  Future<void> setSnoozeMinutes(int minutes) async {
    snoozeMinutes.value = minutes;
    await _prefs.setInt(AppConstants.prefSnoozeMinutes, minutes);
    await _syncToNative();
  }

  Future<void> setAlarmTone(String tone) async {
    alarmTone.value = tone;
    await _prefs.setString(AppConstants.prefAlarmTone, tone);
    await _syncToNative();
  }

  Future<void> toggleTestSound(String tone) async {
    if (_audioService.isPlayingPreview.value) {
      await _audioService.stopPreview();
    } else {
      await _audioService.playPreview(tone);
    }
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    vibrationEnabled.value = enabled;
    await _prefs.setBool(AppConstants.prefVibrationEnabled, enabled);
    await _syncToNative();
  }

  Future<void> setVibrationIntensity(String intensity) async {
    vibrationIntensity.value = intensity;
    await _prefs.setString(AppConstants.prefVibrationIntensity, intensity);
    await _syncToNative();
  }

  Future<void> setFullScreenAlarm(bool enabled) async {
    fullScreenAlarm.value = enabled;
    await _prefs.setBool(AppConstants.prefFullScreenAlarm, enabled);
    await _syncToNative();
  }

  Future<void> _syncToNative() async {
    await _alarmService.syncAlarmPreferences(
      tone: alarmTone.value,
      vibrationEnabled: vibrationEnabled.value,
      vibrationIntensity: vibrationIntensity.value,
      snoozeMinutes: snoozeMinutes.value,
      fullScreenAlarm: fullScreenAlarm.value,
      languageCode: languageCode.value,
    );
  }

  Future<void> exportBackup() async {
    if (isBackupBusy.value) return;
    isBackupBusy.value = true;
    try {
      final jsonStr = await _settingsRepo.exportAllToJson();
      final dir = await getTemporaryDirectory();
      final fileName =
          'medreminder_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonStr);

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'MedReminder Backup',
      );
      Get.snackbar('app_name'.tr, 'backup_exported'.tr);
    } catch (_) {
      Get.snackbar('app_name'.tr, 'error_generic'.tr);
    } finally {
      isBackupBusy.value = false;
    }
  }

  Future<void> importBackup() async {
    if (isBackupBusy.value) return;
    isBackupBusy.value = true;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;

      final content = await File(result.files.single.path!).readAsString();
      await _settingsRepo.importAllFromJson(content);

      if (Get.isRegistered<SchedulerService>()) {
        await Get.find<SchedulerService>().initializeAndReconcile();
      }
      Get.snackbar('app_name'.tr, 'backup_imported'.tr);
    } catch (_) {
      Get.snackbar('app_name'.tr, 'error_generic'.tr);
    } finally {
      isBackupBusy.value = false;
    }
  }
}
