import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../app/constants/app_constants.dart';

/// Checks and requests Android runtime & special permissions cleanly.
class PermissionService extends GetxService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.alarmChannelName);

  final RxBool notificationsGranted = false.obs;
  final RxBool exactAlarmsGranted = false.obs;
  final RxBool fullScreenGranted = false.obs;
  final RxBool batteryOptimizationIgnored = false.obs;

  Future<PermissionService> init() async {
    await refreshStatuses();
    return this;
  }

  Future<void> refreshStatuses() async {
    try {
      final notifStatus = await Permission.notification.status;
      notificationsGranted.value = notifStatus.isGranted;
    } catch (_) {}

    try {
      final result = await _channel.invokeMethod<dynamic>('getPermissionStatuses');
      if (result is Map) {
        exactAlarmsGranted.value = result['exactAlarms'] == true;
        fullScreenGranted.value = result['fullScreen'] == true;
        batteryOptimizationIgnored.value = result['batteryIgnored'] == true;
      }
    } on PlatformException catch (e) {
      debugPrint('PermissionService refresh error: ${e.message}');
    } on MissingPluginException {
      // Ignored in unit tests
    }
  }

  Future<bool> requestNotifications() async {
    final status = await Permission.notification.request();
    notificationsGranted.value = status.isGranted;
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    return status.isGranted;
  }

  Future<void> requestExactAlarms() async {
    try {
      await _channel.invokeMethod('requestExactAlarmPermission');
    } on PlatformException catch (e) {
      debugPrint('requestExactAlarms error: ${e.message}');
    } on MissingPluginException {
      // Ignored in unit tests.
    }
    await refreshStatuses();
  }

  Future<void> requestFullScreenIntent() async {
    try {
      await _channel.invokeMethod('requestFullScreenPermission');
    } on PlatformException catch (e) {
      debugPrint('requestFullScreenIntent error: ${e.message}');
    } on MissingPluginException {
      // Ignored in unit tests.
    }
    await refreshStatuses();
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _channel.invokeMethod('requestBatteryOptimization');
    } on PlatformException catch (e) {
      debugPrint('requestIgnoreBatteryOptimizations error: ${e.message}');
    } on MissingPluginException {
      // Ignored in unit tests.
    }
    await refreshStatuses();
  }
}
