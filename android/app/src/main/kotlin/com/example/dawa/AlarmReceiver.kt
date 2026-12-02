package com.example.dawa

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import androidx.core.content.ContextCompat

/**
 * Receives exact AlarmManager triggers.
 * 1. Verifies in SQLite that the dose is NOT already Taken.
 * 2. Marks dose as 'due' and schedules the next 5-minute repeat alarm immediately.
 * 3. Starts AlarmForegroundService to play sound, vibrate, and show notification.
 * 4. Emits event to Flutter if active.
 */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val doseLogId = intent.getLongExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, -1L)
        if (doseLogId <= 0L) return

        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "MedReminder:AlarmWakeLock"
        )
        wakeLock.acquire(10_000L)

        try {
            if (NativeDoseDbHelper.isDoseAlreadyTaken(context, doseLogId)) {
                AlarmScheduler.cancelAlarm(context, doseLogId)
                return
            }

            val medicineId = intent.getLongExtra(AlarmScheduler.EXTRA_MEDICINE_ID, -1L)
            val medicineName = intent.getStringExtra(AlarmScheduler.EXTRA_MEDICINE_NAME) ?: ""
            val dosageLabel = intent.getStringExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL) ?: ""
            val scheduledAtIso = intent.getStringExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO) ?: ""
            val snoozeMinutes = AlarmPreferences.getSnoozeMinutes(context)

            val nextRepeatMillis = System.currentTimeMillis() + (snoozeMinutes * 60_000L)
            NativeDoseDbHelper.markDoseDueAndSetNextRepeat(context, doseLogId, nextRepeatMillis)

            // Schedule the automatic 5-minute repeat cycle
            AlarmScheduler.scheduleExactAlarm(
                context = context,
                doseLogId = doseLogId,
                medicineId = medicineId,
                medicineName = medicineName,
                dosageLabel = dosageLabel,
                triggerAtMillis = nextRepeatMillis,
                scheduledAtIso = scheduledAtIso,
                snoozeMinutes = snoozeMinutes
            )

            val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
                action = AlarmForegroundService.ACTION_START_ALARM
                putExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, doseLogId)
                putExtra(AlarmScheduler.EXTRA_MEDICINE_ID, medicineId)
                putExtra(AlarmScheduler.EXTRA_MEDICINE_NAME, medicineName)
                putExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL, dosageLabel)
                putExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO, scheduledAtIso)
            }
            ContextCompat.startForegroundService(context, serviceIntent)

            MainActivity.emitAlarmEvent(
                mapOf(
                    "type" to "alarm_fired",
                    "doseLogId" to doseLogId.toInt(),
                    "medicineId" to medicineId.toInt(),
                    "medicineName" to medicineName,
                    "dosageLabel" to dosageLabel,
                    "scheduledAtIso" to scheduledAtIso
                )
            )
        } finally {
            if (wakeLock.isHeld) {
                wakeLock.release()
            }
        }
    }
}
