package com.example.dawa

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class PendingAlarmRecord(
    val doseLogId: Long,
    val medicineId: Long,
    val medicineName: String,
    val dosageLabel: String,
    val triggerAtMillis: Long,
    val scheduledAtIso: String
)

/**
 * Direct SQLite access to `med_reminder.db` so native Android receivers
 * (AlarmReceiver, AlarmActionReceiver, BootReceiver) can read & update
 * doses even when the Flutter engine is completely closed.
 */
object NativeDoseDbHelper {
    private const val DB_NAME = "med_reminder.db"

    private fun openDb(context: Context): SQLiteDatabase? {
        val dbFile = context.getDatabasePath(DB_NAME)
        if (!dbFile.exists()) return null
        return try {
            SQLiteDatabase.openDatabase(
                dbFile.absolutePath,
                null,
                SQLiteDatabase.OPEN_READWRITE
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun nowIso(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US)
        return sdf.format(Date())
    }

    private fun toIso(millis: Long): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US)
        return sdf.format(Date(millis))
    }

    private fun parseIsoToMillis(iso: String): Long? {
        val patterns = listOf(
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss"
        )
        for (pattern in patterns) {
            try {
                val sdf = SimpleDateFormat(pattern, Locale.US)
                val parsed = sdf.parse(iso)
                if (parsed != null) return parsed.time
            } catch (_: Exception) {
            }
        }
        return null
    }

    fun isDoseAlreadyTaken(context: Context, doseLogId: Long): Boolean {
        val db = openDb(context) ?: return false
        return db.use {
            val cursor = it.rawQuery(
                "SELECT status FROM DoseLogs WHERE id = ? LIMIT 1",
                arrayOf(doseLogId.toString())
            )
            cursor.use { c ->
                if (c.moveToFirst()) {
                    c.getString(0) == "taken"
                } else {
                    true // Dose deleted/missing -> don't ring
                }
            }
        }
    }

    fun markDoseDueAndSetNextRepeat(
        context: Context,
        doseLogId: Long,
        nextRepeatMillis: Long
    ) {
        val db = openDb(context) ?: return
        db.use {
            it.beginTransaction()
            try {
                val now = nowIso()
                val doseCv = ContentValues().apply {
                    put("status", "due")
                    put("updated_at", now)
                }
                it.update("DoseLogs", doseCv, "id = ?", arrayOf(doseLogId.toString()))

                val remCv = ContentValues().apply {
                    put("dose_log_id", doseLogId)
                    put("notification_id", doseLogId.toInt())
                    put("next_alarm_at", toIso(nextRepeatMillis))
                    put("is_active", 1)
                }
                it.insertWithOnConflict(
                    "ActiveReminders",
                    null,
                    remCv,
                    SQLiteDatabase.CONFLICT_REPLACE
                )
                it.setTransactionSuccessful()
            } finally {
                it.endTransaction()
            }
        }
    }

    fun markDoseTaken(context: Context, doseLogId: Long) {
        val db = openDb(context) ?: return
        db.use {
            it.beginTransaction()
            try {
                val now = nowIso()
                var medicineId: Long = -1
                var dosageAmount = 0.0

                val cursor = it.rawQuery(
                    "SELECT medicine_id, dosage_amount FROM DoseLogs WHERE id = ? LIMIT 1",
                    arrayOf(doseLogId.toString())
                )
                cursor.use { c ->
                    if (c.moveToFirst()) {
                        medicineId = c.getLong(0)
                        dosageAmount = c.getDouble(1)
                    }
                }

                val doseCv = ContentValues().apply {
                    put("status", "taken")
                    put("taken_at", now)
                    put("updated_at", now)
                }
                it.update("DoseLogs", doseCv, "id = ?", arrayOf(doseLogId.toString()))

                val remCv = ContentValues().apply {
                    put("is_active", 0)
                }
                it.update(
                    "ActiveReminders",
                    remCv,
                    "dose_log_id = ?",
                    arrayOf(doseLogId.toString())
                )

                if (medicineId > 0 && dosageAmount > 0) {
                    it.execSQL(
                        "UPDATE Medicines SET stock_quantity = MAX(0, stock_quantity - ?), updated_at = ? WHERE id = ?",
                        arrayOf(dosageAmount, now, medicineId)
                    )
                }

                it.setTransactionSuccessful()
            } finally {
                it.endTransaction()
            }
        }
    }

    fun markDoseSnoozed(context: Context, doseLogId: Long, nextAlarmMillis: Long) {
        val db = openDb(context) ?: return
        db.use {
            it.beginTransaction()
            try {
                val now = nowIso()
                it.execSQL(
                    "UPDATE DoseLogs SET status = 'snoozed', snooze_count = snooze_count + 1, updated_at = ? WHERE id = ?",
                    arrayOf(now, doseLogId)
                )

                val remCv = ContentValues().apply {
                    put("dose_log_id", doseLogId)
                    put("notification_id", doseLogId.toInt())
                    put("next_alarm_at", toIso(nextAlarmMillis))
                    put("is_active", 1)
                }
                it.insertWithOnConflict(
                    "ActiveReminders",
                    null,
                    remCv,
                    SQLiteDatabase.CONFLICT_REPLACE
                )
                it.setTransactionSuccessful()
            } finally {
                it.endTransaction()
            }
        }
    }

    fun getPendingRemindersForBoot(context: Context): List<PendingAlarmRecord> {
        val db = openDb(context) ?: return emptyList()
        val list = mutableListOf<PendingAlarmRecord>()
        val seenIds = mutableSetOf<Long>()
        val nowMillis = System.currentTimeMillis()

        db.use {
            // 1. Active repeating / snoozed reminders
            val activeCursor = it.rawQuery(
                """
                SELECT dl.id, dl.medicine_id, dl.medicine_name, dl.dosage_amount, dl.dosage_unit,
                       ar.next_alarm_at, dl.scheduled_at
                FROM ActiveReminders ar
                INNER JOIN DoseLogs dl ON dl.id = ar.dose_log_id
                WHERE ar.is_active = 1 AND dl.status IN ('scheduled', 'due', 'snoozed')
                """.trimIndent(),
                null
            )
            activeCursor.use { c ->
                while (c.moveToNext()) {
                    val id = c.getLong(0)
                    val nextMillis = parseIsoToMillis(c.getString(5)) ?: nowMillis
                    val triggerMillis = if (nextMillis < nowMillis) nowMillis + 4000L else nextMillis
                    val amt = c.getDouble(3)
                    val amtStr = if (amt == amt.toLong().toDouble()) amt.toLong().toString() else amt.toString()
                    list.add(
                        PendingAlarmRecord(
                            doseLogId = id,
                            medicineId = c.getLong(1),
                            medicineName = c.getString(2),
                            dosageLabel = "$amtStr ${c.getString(4)}".trim(),
                            triggerAtMillis = triggerMillis,
                            scheduledAtIso = c.getString(6)
                        )
                    )
                    seenIds.add(id)
                }
            }

            // 2. Upcoming scheduled doses
            val nowStr = toIso(nowMillis - 60_000L)
            val schedCursor = it.rawQuery(
                """
                SELECT dl.id, dl.medicine_id, dl.medicine_name, dl.dosage_amount, dl.dosage_unit,
                       dl.scheduled_at
                FROM DoseLogs dl
                INNER JOIN Medicines m ON m.id = dl.medicine_id
                WHERE m.is_active = 1
                  AND dl.status IN ('scheduled', 'due', 'snoozed')
                  AND dl.scheduled_at >= ?
                """.trimIndent(),
                arrayOf(nowStr)
            )
            schedCursor.use { c ->
                while (c.moveToNext()) {
                    val id = c.getLong(0)
                    if (seenIds.contains(id)) continue
                    val schedIso = c.getString(5)
                    val schedMillis = parseIsoToMillis(schedIso) ?: continue
                    val triggerMillis = if (schedMillis < nowMillis) nowMillis + 4000L else schedMillis
                    val amt = c.getDouble(3)
                    val amtStr = if (amt == amt.toLong().toDouble()) amt.toLong().toString() else amt.toString()
                    list.add(
                        PendingAlarmRecord(
                            doseLogId = id,
                            medicineId = c.getLong(1),
                            medicineName = c.getString(2),
                            dosageLabel = "$amtStr ${c.getString(4)}".trim(),
                            triggerAtMillis = triggerMillis,
                            scheduledAtIso = schedIso
                        )
                    )
                    seenIds.add(id)
                }
            }
        }
        return list
    }
}
