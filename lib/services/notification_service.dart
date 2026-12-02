import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

/// Manages `flutter_local_notifications` for general informational alerts
/// (e.g., low stock alerts) and notification channel registration.
class NotificationService extends GetxService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<NotificationService> init() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(initSettings);
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'med_reminder_stock',
          'Stock Alerts',
          description: 'Notifications when medicine stock is running low',
          importance: Importance.defaultImportance,
        ),
      );
    } catch (e) {
      debugPrint('NotificationService init warning: $e');
    }
    return this;
  }

  Future<void> showLowStockNotification({
    required int medicineId,
    required String medicineName,
    required double remainingQty,
    required String unit,
  }) async {
    try {
      final qtyStr = remainingQty == remainingQty.roundToDouble()
          ? remainingQty.toInt().toString()
          : remainingQty.toString();

      await _plugin.show(
        900000 + medicineId,
        'low_stock_alert'.tr,
        'low_stock_desc'.trParams({
          'name': medicineName,
          'qty': qtyStr,
          'unit': unit,
        }),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'med_reminder_stock',
            'Stock Alerts',
            channelDescription:
                'Notifications when medicine stock is running low',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    } catch (e) {
      debugPrint('showLowStockNotification error: $e');
    }
  }
}
