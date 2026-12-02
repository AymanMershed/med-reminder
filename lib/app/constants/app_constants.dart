/// Application-wide constants for MedReminder.
class AppConstants {
  AppConstants._();

  static const String appName = 'MedReminder';
  static const String appVersion = '1.0.0';
  static const String databaseName = 'med_reminder.db';
  static const int databaseVersion = 1;

  // SharedPreferences Keys
  static const String prefOnboardingDone = 'onboarding_done';
  static const String prefThemeMode = 'theme_mode'; // system, light, dark
  static const String prefLocale = 'app_locale'; // ar, en
  static const String prefSnoozeMinutes = 'snooze_minutes';
  static const String prefAlarmTone = 'alarm_tone';
  static const String prefVibrationEnabled = 'vibration_enabled';
  static const String prefVibrationIntensity = 'vibration_intensity'; // light, medium, strong
  static const String prefFullScreenAlarm = 'full_screen_alarm';

  // Defaults
  static const int defaultSnoozeMinutes = 5;
  static const String defaultAlarmTone = 'classic_alarm';
  static const String defaultVibrationIntensity = 'strong';
  static const int scheduleHorizonDays = 14;

  // Native Android MethodChannel & EventChannel
  static const String alarmChannelName = 'com.example.dawa/alarm';
  static const String alarmEventChannelName = 'com.example.dawa/alarm_events';

  // Available built-in alarm tones
  static const List<String> alarmTones = [
    'classic_alarm',
    'gentle_chime',
    'soft_bell',
    'system_alarm',
  ];
}
