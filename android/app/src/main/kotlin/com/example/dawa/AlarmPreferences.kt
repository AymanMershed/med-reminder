package com.example.dawa

import android.content.Context

object AlarmPreferences {
    private const val PREF_NAME = "med_reminder_native"

    fun save(
        context: Context,
        tone: String,
        vibrationEnabled: Boolean,
        vibrationIntensity: String,
        snoozeMinutes: Int,
        fullScreenAlarm: Boolean,
        languageCode: String
    ) {
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString("tone", tone)
            .putBoolean("vibrationEnabled", vibrationEnabled)
            .putString("vibrationIntensity", vibrationIntensity)
            .putInt("snoozeMinutes", snoozeMinutes)
            .putBoolean("fullScreenAlarm", fullScreenAlarm)
            .putString("languageCode", languageCode)
            .apply()
    }

    fun getTone(context: Context): String =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getString("tone", "classic_alarm") ?: "classic_alarm"

    fun isVibrationEnabled(context: Context): Boolean =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getBoolean("vibrationEnabled", true)

    fun getVibrationIntensity(context: Context): String =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getString("vibrationIntensity", "strong") ?: "strong"

    fun getSnoozeMinutes(context: Context): Int =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getInt("snoozeMinutes", 5)

    fun isFullScreenAlarm(context: Context): Boolean =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getBoolean("fullScreenAlarm", true)

    fun getLanguageCode(context: Context): String =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getString("languageCode", "ar") ?: "ar"
}
