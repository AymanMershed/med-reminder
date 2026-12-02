package com.example.dawa

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Restores all active repeating reminders and upcoming scheduled alarms
 * after device reboot, app update, or time/timezone changes.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            rescheduleAll(context)
        }
    }

    companion object {
        fun rescheduleAll(context: Context) {
            val snoozeMin = AlarmPreferences.getSnoozeMinutes(context)
            val records = NativeDoseDbHelper.getPendingRemindersForBoot(context)
            for (rec in records) {
                AlarmScheduler.scheduleExactAlarm(
                    context = context,
                    doseLogId = rec.doseLogId,
                    medicineId = rec.medicineId,
                    medicineName = rec.medicineName,
                    dosageLabel = rec.dosageLabel,
                    triggerAtMillis = rec.triggerAtMillis,
                    scheduledAtIso = rec.scheduledAtIso,
                    snoozeMinutes = snoozeMin
                )
            }
        }
    }
}
