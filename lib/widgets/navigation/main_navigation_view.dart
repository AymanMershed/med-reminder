import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../views/history/history_view.dart';
import '../../views/home/home_view.dart';
import '../../views/medicines/medicines_view.dart';
import '../../views/schedule/schedule_view.dart';
import '../../views/settings/settings_view.dart';

/// Persistent 5-tab bottom navigation shell preserving state via IndexedStack.
class MainNavigationView extends StatefulWidget {
  const MainNavigationView({super.key});

  @override
  State<MainNavigationView> createState() => _MainNavigationViewState();
}

class _MainNavigationViewState extends State<MainNavigationView> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    HomeView(),
    MedicinesView(),
    ScheduleView(),
    HistoryView(),
    SettingsView(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final secondary = isDark ? AppColors.secondaryDark : AppColors.secondaryLight;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: theme.dividerColor, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() => _currentIndex = index);
            },
            backgroundColor: theme.cardColor,
            elevation: 0,
            indicatorColor: AppColors.primarySoft(isDark),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.home_outlined, color: secondary),
                selectedIcon: Icon(Icons.home_rounded, color: primary),
                label: 'nav_home'.tr,
              ),
              NavigationDestination(
                icon: Icon(Icons.medication_outlined, color: secondary),
                selectedIcon: Icon(Icons.medication_rounded, color: primary),
                label: 'nav_medicines'.tr,
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined, color: secondary),
                selectedIcon: Icon(Icons.calendar_month_rounded, color: primary),
                label: 'nav_schedule'.tr,
              ),
              NavigationDestination(
                icon: Icon(Icons.history_outlined, color: secondary),
                selectedIcon: Icon(Icons.history_rounded, color: primary),
                label: 'nav_history'.tr,
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined, color: secondary),
                selectedIcon: Icon(Icons.settings_rounded, color: primary),
                label: 'nav_settings'.tr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
