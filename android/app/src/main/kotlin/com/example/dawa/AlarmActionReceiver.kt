package com.example.dawa

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles notification action buttons ("Taken" and "Snooze 5 min")
 * independently of whether the Flutter UI is open or closed.
 */
class AlarmActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_TAKEN = "com.example.dawa.ACTION_TAKEN"
        const val ACTION_SNOOZE = "com.example.dawa.ACTION_SNOOZE"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val doseLogId = intent.getLongExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, -1L)
        if (doseLogId <= 0L) return

        // Always stop the foreground alarm sound & vibration immediately
        val stopIntent = Intent(context, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_STOP_ALARM
        }
        context.startService(stopIntent)

        when (intent.action) {
            ACTION_TAKEN -> {
                AlarmScheduler.cancelAlarm(context, doseLogId)
                NativeDoseDbHelper.markDoseTaken(context, doseLogId)
                MainActivity.emitAlarmEvent(
                    mapOf(
                        "type" to "dose_taken",
                        "doseLogId" to doseLogId.toInt()
                    )
                )
            }

            ACTION_SNOOZE -> {
                val snoozeMin = AlarmPreferences.getSnoozeMinutes(context)
                val nextAlarmMillis = System.currentTimeMillis() + (snoozeMin * 60_000L)

                AlarmScheduler.cancelAlarm(context, doseLogId)
                NativeDoseDbHelper.markDoseSnoozed(context, doseLogId, nextAlarmMillis)

                val medicineId = intent.getLongExtra(AlarmScheduler.EXTRA_MEDICINE_ID, -1L)
                val medicineName = intent.getStringExtra(AlarmScheduler.EXTRA_MEDICINE_NAME) ?: ""
                val dosageLabel = intent.getStringExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL) ?: ""
                val scheduledAtIso = intent.getStringExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO) ?: ""

                AlarmScheduler.scheduleExactAlarm(
                    context = context,
                    doseLogId = doseLogId,
                    medicineId = medicineId,
                    medicineName = medicineName,
                    dosageLabel = dosageLabel,
                    triggerAtMillis = nextAlarmMillis,
                    scheduledAtIso = scheduledAtIso,
                    snoozeMinutes = snoozeMin
                )

                MainActivity.emitAlarmEvent(
                    mapOf(
                        "type" to "dose_snoozed",
                        "doseLogId" to doseLogId.toInt()
                    )
                )
            }
        }
    }
}
