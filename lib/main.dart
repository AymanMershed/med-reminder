import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'app/bindings/initial_binding.dart';
import 'app/constants/app_constants.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'app/translations/app_translations.dart';
import 'views/alarm/alarm_view.dart';
import 'views/history/history_view.dart';
import 'views/home/home_view.dart';
import 'views/medicine_form/medicine_form_view.dart';
import 'views/medicines/medicine_detail_view.dart';
import 'views/medicines/medicines_view.dart';
import 'views/onboarding/onboarding_view.dart';
import 'views/schedule/schedule_view.dart';
import 'views/settings/permissions_view.dart';
import 'views/settings/settings_view.dart';
import 'views/splash/splash_view.dart';
import 'views/statistics/statistics_view.dart';
import 'widgets/navigation/main_navigation_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MedReminderApp());
}

class MedReminderApp extends StatelessWidget {
  const MedReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      initialBinding: InitialBinding(),
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      translations: AppTranslations(),
      locale: const Locale('ar'),
      fallbackLocale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: AppRoutes.splash,
      getPages: [
        GetPage(name: AppRoutes.splash, page: () => const SplashView()),
        GetPage(name: AppRoutes.onboarding, page: () => const OnboardingView()),
        GetPage(name: AppRoutes.main, page: () => const MainNavigationView()),
        GetPage(name: AppRoutes.home, page: () => const HomeView()),
        GetPage(name: AppRoutes.medicines, page: () => const MedicinesView()),
        GetPage(
          name: AppRoutes.medicineForm,
          page: () => const MedicineFormView(),
        ),
        GetPage(
          name: AppRoutes.medicineDetail,
          page: () => const MedicineDetailView(),
        ),
        GetPage(name: AppRoutes.schedule, page: () => const ScheduleView()),
        GetPage(name: AppRoutes.history, page: () => const HistoryView()),
        GetPage(name: AppRoutes.statistics, page: () => const StatisticsView()),
        GetPage(name: AppRoutes.settings, page: () => const SettingsView()),
        GetPage(
          name: AppRoutes.permissions,
          page: () => const PermissionsView(),
        ),
        GetPage(name: AppRoutes.alarm, page: () => const AlarmView()),
      ],
    );
  }
}
