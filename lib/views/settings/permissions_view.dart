import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../services/permission_service.dart';
import '../../widgets/common/app_card.dart';

/// Displays Android permission statuses and provides direct enable actions.
class PermissionsView extends StatefulWidget {
  const PermissionsView({super.key});

  @override
  State<PermissionsView> createState() => _PermissionsViewState();
}

class _PermissionsViewState extends State<PermissionsView>
    with WidgetsBindingObserver {
  final PermissionService _permService = Get.find<PermissionService>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _permService.refreshStatuses();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _permService.refreshStatuses();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('permissions_status'.tr)),
      body: Obx(() {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _PermissionTile(
              icon: Icons.notifications_active_rounded,
              title: 'perm_notifications'.tr,
              description: 'perm_notifications_desc'.tr,
              granted: _permService.notificationsGranted.value,
              onEnable: _permService.requestNotifications,
            ),
            const SizedBox(height: 12),
            _PermissionTile(
              icon: Icons.alarm_on_rounded,
              title: 'perm_exact_alarm'.tr,
              description: 'perm_exact_alarm_desc'.tr,
              granted: _permService.exactAlarmsGranted.value,
              onEnable: _permService.requestExactAlarms,
            ),
            const SizedBox(height: 12),
            _PermissionTile(
              icon: Icons.fullscreen_rounded,
              title: 'perm_full_screen'.tr,
              description: 'perm_full_screen_desc'.tr,
              granted: _permService.fullScreenGranted.value,
              onEnable: _permService.requestFullScreenIntent,
            ),
            const SizedBox(height: 12),
            _PermissionTile(
              icon: Icons.battery_saver_rounded,
              title: 'perm_battery'.tr,
              description: 'perm_battery_desc'.tr,
              granted: _permService.batteryOptimizationIgnored.value,
              onEnable: _permService.requestIgnoreBatteryOptimizations,
            ),
            const SizedBox(height: 20),
            AppCard(
              color: AppColors.warningSoft(
                Theme.of(context).brightness == Brightness.dark,
              ),
              borderSide: BorderSide(
                color: AppColors.warning.withValues(alpha: 0.4),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'perm_note'.tr,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final VoidCallback onEnable;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onEnable,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = granted ? AppColors.success : AppColors.warning;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  granted ? 'perm_granted'.tr : 'perm_denied'.tr,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(description, style: Theme.of(context).textTheme.bodyMedium),
          if (!granted) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OutlinedButton(
                onPressed: onEnable,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(110, 40),
                ),
                child: Text('perm_enable'.tr),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
