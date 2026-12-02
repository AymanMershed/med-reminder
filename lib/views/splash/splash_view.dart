import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/constants/app_colors.dart';
import '../../app/constants/app_constants.dart';
import '../../app/routes/app_routes.dart';
import '../../controllers/notification_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../services/alarm_service.dart';
import '../../services/audio_service.dart';
import '../../services/database_service.dart';
import '../../services/notification_service.dart';
import '../../services/permission_service.dart';
import '../../services/scheduler_service.dart';

/// Professional Splash Screen that stays visible for 2 seconds while safely
/// initializing SQLite, settings, notifications, and alarm reconciliation.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _animController.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final minSplashDelay = Future<void>.delayed(const Duration(seconds: 2));

    final Future<void> initTask = _initializeApp().timeout(
      const Duration(seconds: 4),
      onTimeout: () {
        debugPrint('Splash initialization timed out');
      },
    );

    await Future.wait<void>([minSplashDelay, initTask]);

    if (!mounted) return;

    if (!_onboardingDone) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else {
      Get.offAllNamed(AppRoutes.main);
    }

    await _safeRun(
      'CheckLaunchAlarm',
      () => Get.find<NotificationController>().checkLaunchAlarm(),
    );
  }

  bool _onboardingDone = false;

  Future<void> _initializeApp() async {
    await _safeRun('DatabaseService', () => Get.find<DatabaseService>().init());
    await _safeRun('AlarmService', () => Get.find<AlarmService>().init());
    await _safeRun('AudioService', () => Get.find<AudioService>().init());
    await _safeRun(
      'NotificationService',
      () => Get.find<NotificationService>().init(),
    );
    await _safeRun(
      'PermissionService',
      () => Get.find<PermissionService>().init(),
    );

    await _safeRun('SettingsController', () async {
      final settingsCtrl = Get.find<SettingsController>();
      await settingsCtrl.loadSettings();
      Get.changeThemeMode(settingsCtrl.themeMode.value);
      Get.updateLocale(Locale(settingsCtrl.languageCode.value));
    });

    await _safeRun(
      'SchedulerService',
      () => Get.find<SchedulerService>().initializeAndReconcile(),
    );

    await _safeRun('SharedPreferences', () async {
      final prefs = await SharedPreferences.getInstance();
      _onboardingDone =
          prefs.getBool(AppConstants.prefOnboardingDone) ?? false;
    });
  }

  Future<void> _safeRun(String label, Future<dynamic> Function() action) async {
    try {
      await action();
    } catch (e, st) {
      debugPrint('Splash init error [$label]: $e\n$st');
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.28),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.medication_rounded,
                        color: Colors.white,
                        size: 52,
                      ),
                      Positioned(
                        top: 18,
                        right: 18,
                        child: Icon(
                          Icons.notifications_active_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'app_subtitle'.tr,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
