package com.example.dawa

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL = "com.example.dawa/alarm"
        private const val EVENT_CHANNEL = "com.example.dawa/alarm_events"
        private var eventSink: EventChannel.EventSink? = null

        fun emitAlarmEvent(data: Map<String, Any?>) {
            eventSink?.success(data)
        }
    }

    private var launchAlarmPayload: Map<String, Any?>? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = extractAlarmPayload(intent)
        if (payload != null) {
            emitAlarmEvent(payload + mapOf("type" to "open_alarm"))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launchAlarmPayload = extractAlarmPayload(intent)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAlarm" -> {
                        val doseLogId = (call.argument<Number>("doseLogId") ?: 0).toLong()
                        val medicineId = (call.argument<Number>("medicineId") ?: 0).toLong()
                        val medicineName = call.argument<String>("medicineName") ?: ""
                        val dosageLabel = call.argument<String>("dosageLabel") ?: ""
                        val triggerAtMillis = (call.argument<Number>("triggerAtMillis") ?: 0).toLong()
                        val scheduledAtIso = call.argument<String>("scheduledAtIso") ?: ""
                        val snoozeMinutes = (call.argument<Number>("snoozeMinutes") ?: 5).toInt()

                        AlarmScheduler.scheduleExactAlarm(
                            context = this,
                            doseLogId = doseLogId,
                            medicineId = medicineId,
                            medicineName = medicineName,
                            dosageLabel = dosageLabel,
                            triggerAtMillis = triggerAtMillis,
                            scheduledAtIso = scheduledAtIso,
                            snoozeMinutes = snoozeMinutes
                        )
                        result.success(true)
                    }

                    "cancelAlarm" -> {
                        val doseLogId = (call.argument<Number>("doseLogId") ?: 0).toLong()
                        AlarmScheduler.cancelAlarm(this, doseLogId)
                        result.success(true)
                    }

                    "stopAlarm" -> {
                        val doseLogId = (call.argument<Number>("doseLogId") ?: 0).toLong()
                        val stopIntent = Intent(this, AlarmForegroundService::class.java).apply {
                            action = AlarmForegroundService.ACTION_STOP_ALARM
                        }
                        startService(stopIntent)
                        if (doseLogId > 0) {
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            nm.cancel(doseLogId.toInt())
                        }
                        result.success(true)
                    }

                    "syncPreferences" -> {
                        AlarmPreferences.save(
                            context = this,
                            tone = call.argument<String>("tone") ?: "classic_alarm",
                            vibrationEnabled = call.argument<Boolean>("vibrationEnabled") ?: true,
                            vibrationIntensity = call.argument<String>("vibrationIntensity") ?: "strong",
                            snoozeMinutes = (call.argument<Number>("snoozeMinutes") ?: 5).toInt(),
                            fullScreenAlarm = call.argument<Boolean>("fullScreenAlarm") ?: true,
                            languageCode = call.argument<String>("languageCode") ?: "ar"
                        )
                        result.success(true)
                    }

                    "getLaunchAlarm" -> {
                        result.success(launchAlarmPayload)
                        launchAlarmPayload = null
                    }

                    "rescheduleAll" -> {
                        BootReceiver.rescheduleAll(this)
                        result.success(true)
                    }

                    "playPreviewTone" -> {
                        val tone = call.argument<String>("tone") ?: "classic_alarm"
                        AlarmForegroundService.playPreviewTone(this, tone)
                        result.success(true)
                    }

                    "stopPreviewTone" -> {
                        AlarmForegroundService.stopPreviewTone()
                        result.success(true)
                    }

                    "stopAllAudio" -> {
                        AlarmForegroundService.stopAllAudio(this)
                        result.success(true)
                    }

                    "getPermissionStatuses" -> {
                        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager

                        val exactAlarms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            am.canScheduleExactAlarms()
                        } else {
                            true
                        }
                        val fullScreen = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            nm.canUseFullScreenIntent()
                        } else {
                            true
                        }
                        val batteryIgnored = pm.isIgnoringBatteryOptimizations(packageName)

                        result.success(
                            mapOf(
                                "exactAlarms" to exactAlarms,
                                "fullScreen" to fullScreen,
                                "batteryIgnored" to batteryIgnored
                            )
                        )
                    }

                    "requestExactAlarmPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val i = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(i)
                        }
                        result.success(true)
                    }

                    "requestFullScreenPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val i = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(i)
                        }
                        result.success(true)
                    }

                    "requestBatteryOptimization" -> {
                        val i = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(i)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun extractAlarmPayload(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val doseLogId = intent.getLongExtra(AlarmScheduler.EXTRA_DOSE_LOG_ID, -1L)
        if (doseLogId <= 0L) return null
        return mapOf(
            "doseLogId" to doseLogId.toInt(),
            "medicineId" to intent.getLongExtra(AlarmScheduler.EXTRA_MEDICINE_ID, -1L).toInt(),
            "medicineName" to (intent.getStringExtra(AlarmScheduler.EXTRA_MEDICINE_NAME) ?: ""),
            "dosageLabel" to (intent.getStringExtra(AlarmScheduler.EXTRA_DOSAGE_LABEL) ?: ""),
            "scheduledAtIso" to (intent.getStringExtra(AlarmScheduler.EXTRA_SCHEDULED_AT_ISO) ?: "")
        )
    }
}
