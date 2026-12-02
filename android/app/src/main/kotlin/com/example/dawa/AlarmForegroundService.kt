package com.example.dawa

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat

class AlarmForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "med_reminder_alarm"
        const val ACTION_START_ALARM = "com.example.dawa.ACTION_START_ALARM"
        const val ACTION_STOP_ALARM = "com.example.dawa.ACTION_STOP_ALARM"

        private var mediaPlayer: MediaPlayer? = null
        private var previewPlayer: MediaPlayer? = null
        private var vibrator: Vibrator? = null

        fun playPreviewTone(context: Context, toneKey: String) {
            stopPreviewTone()
            try {
                val uri = resolveToneUri(context, toneKey)
                previewPlayer = MediaPlayer().apply {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    setDataSource(context, uri)
                    isLooping = false
                    prepare()
                    start()
                }
            } catch (_: Exception) {
            }
        }

        fun stopPreviewTone() {
            try {
                previewPlayer?.stop()
                previewPlayer?.release()
            } catch (_: Exception) {
            }
            previewPlayer = null
        }

        fun stopAllAudio(context: Context) {
            stopPreviewTone()
            try {
                mediaPlayer?.stop()
                mediaPlayer?.release()
            } catch (_: Exception) {
            }
            mediaPlayer = null
            stopVibration(context)
        }

        private fun resolveToneUri(context: Context, toneKey: String): Uri {
            val resId = when (toneKey) {
                "gentle_chime" -> R.raw.gentle_chime
                "soft_bell" -> R.raw.soft_bell
                "classic_alarm" -> R.raw.classic_alarm
                else -> 0
            }
            if (resId != 0) {
                return Uri.parse("android.resource://${context.packageName}/$resId")
            }
            return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }

        private fun stopVibration(context: Context) {
            try {
                val vib = vibrator ?: getVibrator(context)
                vib.cancel()
            } catch (_: Exception) {
            }
            vibrator = null
        }

        private fun getVibrator(context: Context): Vibrator {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP_ALARM) {
            stopAllAudio(this)
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val doseLogId = intent?.getLongExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, -1L) ?: -1L
        val medicineId = intent?.getLongExtra(AlarmScheduler.EXTRA_MEDICINE_ID, -1L) ?: -1L
        val medicineName = intent?.getStringExtra(AlarmScheduler.EXTRA_MEDICINE_NAME) ?: "MedReminder"
        val dosageLabel = intent?.getStringExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL) ?: ""
        val scheduledAtIso = intent?.getStringExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO) ?: ""

        createAlarmChannel()
        val notification = buildAlarmNotification(
            doseLogId = doseLogId,
            medicineId = medicineId,
            medicineName = medicineName,
            dosageLabel = dosageLabel,
            scheduledAtIso = scheduledAtIso
        )

        val notifId = if (doseLogId > 0) doseLogId.toInt() else 1001
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                notifId,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(notifId, notification)
        }

        startAlarmAudioAndVibration()
        return START_STICKY
    }

    private fun createAlarmChannel() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val existing = nm.getNotificationChannel(CHANNEL_ID)
        if (existing == null) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Medication Alarms",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Critical repeating medication reminders"
                enableVibration(false) // Handled explicitly by service
                setSound(null, null)   // Handled explicitly by service MediaPlayer
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildAlarmNotification(
        doseLogId: Long,
        medicineId: Long,
        medicineName: String,
        dosageLabel: String,
        scheduledAtIso: String
    ): Notification {
        val isArabic = AlarmPreferences.getLanguageCode(this) == "ar"
        val snoozeMin = AlarmPreferences.getSnoozeMinutes(this)

        val title = if (isArabic) "حان موعد الدواء: $medicineName" else "Time for $medicineName"
        val body = if (isArabic) "الجرعة: $dosageLabel" else "Dosage: $dosageLabel"
        val takenLabel = if (isArabic) "أخذت الدواء" else "Taken"
        val snoozeLabel = if (isArabic) "ذكّرني بعد $snoozeMin دقائق" else "Snooze $snoozeMin min"

        val openIntent = Intent(this, MainActivity::class.java).apply {
            this.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, doseLogId)
            putExtra(AlarmScheduler.EXTRA_MEDICINE_ID, medicineId)
            putExtra(AlarmScheduler.EXTRA_MEDICINE_NAME, medicineName)
            putExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL, dosageLabel)
            putExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO, scheduledAtIso)
        }
        val openPending = PendingIntent.getActivity(
            this,
            doseLogId.toInt(),
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val takenIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = AlarmActionReceiver.ACTION_TAKEN
            putExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, doseLogId)
        }
        val takenPending = PendingIntent.getBroadcast(
            this,
            doseLogId.toInt() + 100_000,
            takenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val snoozeIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = AlarmActionReceiver.ACTION_SNOOZE
            putExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, doseLogId)
            putExtra(AlarmScheduler.EXTRA_MEDICINE_ID, medicineId)
            putExtra(AlarmScheduler.EXTRA_MEDICINE_NAME, medicineName)
            putExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL, dosageLabel)
            putExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO, scheduledAtIso)
        }
        val snoozePending = PendingIntent.getBroadcast(
            this,
            doseLogId.toInt() + 200_000,
            snoozeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(openPending)
            .addAction(0, takenLabel, takenPending)
            .addAction(0, snoozeLabel, snoozePending)

        if (AlarmPreferences.isFullScreenAlarm(this)) {
            builder.setFullScreenIntent(openPending, true)
        }

        return builder.build()
    }

    private fun startAlarmAudioAndVibration() {
        stopAllAudio(this)

        try {
            val toneKey = AlarmPreferences.getTone(this)
            val uri = resolveToneUri(this, toneKey)
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(this@AlarmForegroundService, uri)
                isLooping = true
                prepare()
                start()
            }
        } catch (_: Exception) {
        }

        if (AlarmPreferences.isVibrationEnabled(this)) {
            try {
                val vib = getVibrator(this)
                vibrator = vib
                val pattern = when (AlarmPreferences.getVibrationIntensity(this)) {
                    "light" -> longArrayOf(0, 250, 750)
                    "medium" -> longArrayOf(0, 450, 550)
                    else -> longArrayOf(0, 700, 400)
                }
                vib.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } catch (_: Exception) {
            }
        }
    }

    override fun onDestroy() {
        stopAllAudio(this)
        super.onDestroy()
    }
}
