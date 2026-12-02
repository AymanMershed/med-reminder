import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../app/constants/app_constants.dart';

/// Bridge between Flutter and Native Android Kotlin AlarmManager,
/// BroadcastReceivers, ForegroundService, and Notification Actions.
class AlarmService extends GetxService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.alarmChannelName);
  static const EventChannel _eventChannel =
      EventChannel(AppConstants.alarmEventChannelName);

  StreamSubscription<dynamic>? _eventSub;
  final _alarmEventsController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get alarmEvents => _alarmEventsController.stream;

  Future<AlarmService> init() async {
    _eventSub = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          _alarmEventsController.add(Map<String, dynamic>.from(event));
        }
      },
      onError: (Object err) {
        debugPrint('AlarmService EventChannel error: $err');
      },
    );
    return this;
  }

  /// Schedules an exact Android alarm for [doseLogId] at [triggerAt].
  Future<void> scheduleExactAlarm({
    required int doseLogId,
    required int medicineId,
    required String medicineName,
    required String dosageLabel,
    required DateTime triggerAt,
    required DateTime scheduledAt,
    int snoozeMinutes = AppConstants.defaultSnoozeMinutes,
  }) async {
    try {
      await _channel.invokeMethod('scheduleAlarm', {
        'doseLogId': doseLogId,
        'medicineId': medicineId,
        'medicineName': medicineName,
        'dosageLabel': dosageLabel,
        'triggerAtMillis': triggerAt.millisecondsSinceEpoch,
        'scheduledAtIso': scheduledAt.toIso8601String(),
        'snoozeMinutes': snoozeMinutes,
      });
    } on PlatformException catch (e) {
      debugPrint('Failed to schedule native alarm: ${e.message}');
    } on MissingPluginException {
      // Running in unit tests or non-Android platform
    }
  }

  /// Cancels any pending AlarmManager alarm and active notification for [doseLogId].
  Future<void> cancelAlarm(int doseLogId) async {
    try {
      await _channel.invokeMethod('cancelAlarm', {'doseLogId': doseLogId});
    } on PlatformException catch (e) {
      debugPrint('Failed to cancel native alarm: ${e.message}');
    } on MissingPluginException {
      // Ignored in tests
    }
  }

  /// Cancels multiple alarms at once.
  Future<void> cancelAlarms(List<int> doseLogIds) async {
    for (final id in doseLogIds) {
      await cancelAlarm(id);
    }
  }

  /// Stops currently ringing alarm sound & vibration and dismisses its notification.
  Future<void> stopRingingAlarm(int doseLogId) async {
    try {
      await _channel.invokeMethod('stopAlarm', {'doseLogId': doseLogId});
    } on PlatformException catch (e) {
      debugPrint('Failed to stop native alarm: ${e.message}');
    } on MissingPluginException {
      // Ignored in tests
    }
  }

  /// Syncs alarm preferences (tone, vibration, snoozeMinutes, fullScreen) to Android SharedPreferences
  /// so native BroadcastReceivers & ForegroundService can read them when Flutter is closed.
  Future<void> syncAlarmPreferences({
    required String tone,
    required bool vibrationEnabled,
    required String vibrationIntensity,
    required int snoozeMinutes,
    required bool fullScreenAlarm,
    required String languageCode,
  }) async {
    try {
      await _channel.invokeMethod('syncPreferences', {
        'tone': tone,
        'vibrationEnabled': vibrationEnabled,
        'vibrationIntensity': vibrationIntensity,
        'snoozeMinutes': snoozeMinutes,
        'fullScreenAlarm': fullScreenAlarm,
        'languageCode': languageCode,
      });
    } on PlatformException catch (e) {
      debugPrint('Failed to sync alarm preferences: ${e.message}');
    } on MissingPluginException {
      // Ignored in tests
    }
  }

  /// Returns pending alarm payload if the app was launched from a full-screen alarm or notification tap.
  Future<Map<String, dynamic>?> getLaunchAlarmPayload() async {
    try {
      final result = await _channel.invokeMethod<dynamic>('getLaunchAlarm');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint('Failed to get launch alarm: ${e.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Triggers native Boot/Recovery rescheduler.
  Future<void> rescheduleAllNative() async {
    try {
      await _channel.invokeMethod('rescheduleAll');
    } on PlatformException catch (e) {
      debugPrint('Failed to trigger native rescheduleAll: ${e.message}');
    } on MissingPluginException {
      // Ignored in tests
    }
  }

  @override
  void onClose() {
    _eventSub?.cancel();
    _alarmEventsController.close();
    super.onClose();
  }
}
