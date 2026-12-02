import 'package:sqflite/sqflite.dart';
import '../databases/app_database.dart';
import '../models/active_reminder_model.dart';
import '../models/dose_log_model.dart';

/// Repository for `DoseLogs` and `ActiveReminders` tables.
class DoseLogRepository {
  final AppDatabase _appDatabase;

  DoseLogRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<Database> get _db => _appDatabase.database;

  /// Inserts a dose log if `(medicine_id, scheduled_at)` does not already exist.
  /// Returns the row ID (existing or newly inserted).
  Future<int> insertOrIgnore(DoseLogModel log) async {
    final db = await _db;
    final id = await db.insert(
      'DoseLogs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    if (id != 0) return id;

    final existing = await db.query(
      'DoseLogs',
      columns: ['id'],
      where: 'medicine_id = ? AND scheduled_at = ?',
      whereArgs: [log.medicineId, log.scheduledAt.toIso8601String()],
      limit: 1,
    );
    return existing.isNotEmpty ? existing.first['id'] as int : 0;
  }

  Future<DoseLogModel?> getById(int id) async {
    final db = await _db;
    final rows = await db.query(
      'DoseLogs',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DoseLogModel.fromMap(rows.first);
  }

  Future<List<DoseLogModel>> getByDateRange(
    DateTime start,
    DateTime end, {
    int? medicineId,
    DoseStatus? status,
  }) async {
    final db = await _db;
    final whereClauses = <String>['scheduled_at >= ? AND scheduled_at <= ?'];
    final whereArgs = <dynamic>[
      start.toIso8601String(),
      end.toIso8601String(),
    ];

    if (medicineId != null) {
      whereClauses.add('medicine_id = ?');
      whereArgs.add(medicineId);
    }
    if (status != null) {
      whereClauses.add('status = ?');
      whereArgs.add(status.name);
    }

    final rows = await db.query(
      'DoseLogs',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'scheduled_at ASC',
    );
    return rows.map(DoseLogModel.fromMap).toList();
  }

  Future<List<DoseLogModel>> getHistory({
    DateTime? start,
    DateTime? end,
    int? medicineId,
    DoseStatus? status,
  }) async {
    final db = await _db;
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (start != null) {
      whereClauses.add('scheduled_at >= ?');
      whereArgs.add(start.toIso8601String());
    }
    if (end != null) {
      whereClauses.add('scheduled_at <= ?');
      whereArgs.add(end.toIso8601String());
    }
    if (medicineId != null) {
      whereClauses.add('medicine_id = ?');
      whereArgs.add(medicineId);
    }
    if (status != null) {
      whereClauses.add('status = ?');
      whereArgs.add(status.name);
    }

    final rows = await db.query(
      'DoseLogs',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'scheduled_at DESC',
    );
    return rows.map(DoseLogModel.fromMap).toList();
  }

  /// Gets future pending dose logs (used for cancelling/rescheduling alarms).
  Future<List<DoseLogModel>> getFuturePendingForMedicine(
    int medicineId,
    DateTime from,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'DoseLogs',
      where:
          "medicine_id = ? AND scheduled_at >= ? AND status IN ('scheduled', 'due', 'snoozed')",
      whereArgs: [medicineId, from.toIso8601String()],
      orderBy: 'scheduled_at ASC',
    );
    return rows.map(DoseLogModel.fromMap).toList();
  }

  /// Gets all pending dose logs from [from] onwards across all medicines.
  Future<List<DoseLogModel>> getAllPendingFrom(DateTime from) async {
    final db = await _db;
    final rows = await db.query(
      'DoseLogs',
      where:
          "scheduled_at >= ? AND status IN ('scheduled', 'due', 'snoozed')",
      whereArgs: [from.toIso8601String()],
      orderBy: 'scheduled_at ASC',
    );
    return rows.map(DoseLogModel.fromMap).toList();
  }

  /// Deletes future scheduled (not yet taken/missed) doses for a medicine.
  Future<List<int>> deleteFutureScheduledForMedicine(
    int medicineId,
    DateTime from,
  ) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'DoseLogs',
        columns: ['id'],
        where:
            "medicine_id = ? AND scheduled_at >= ? AND status IN ('scheduled', 'due', 'snoozed')",
        whereArgs: [medicineId, from.toIso8601String()],
      );
      final ids = rows.map((r) => r['id'] as int).toList();
      if (ids.isNotEmpty) {
        await txn.delete(
          'DoseLogs',
          where:
              "medicine_id = ? AND scheduled_at >= ? AND status IN ('scheduled', 'due', 'snoozed')",
          whereArgs: [medicineId, from.toIso8601String()],
        );
      }
      return ids;
    });
  }

  /// Marks a dose as Taken and deactivates its ActiveReminder atomically.
  Future<void> markTaken(int doseLogId, DateTime takenAt) async {
    final db = await _db;
    final nowIso = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'DoseLogs',
        {
          'status': DoseStatus.taken.name,
          'taken_at': takenAt.toIso8601String(),
          'updated_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [doseLogId],
      );
      await txn.update(
        'ActiveReminders',
        {'is_active': 0},
        where: 'dose_log_id = ?',
        whereArgs: [doseLogId],
      );
    });
  }

  /// Marks a dose as Snoozed, increments snooze_count, and updates ActiveReminder.
  Future<void> markSnoozed(int doseLogId, DateTime nextAlarmAt) async {
    final db = await _db;
    final nowIso = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE DoseLogs SET status = ?, snooze_count = snooze_count + 1, updated_at = ? WHERE id = ?',
        [DoseStatus.snoozed.name, nowIso, doseLogId],
      );
      await txn.insert(
        'ActiveReminders',
        ActiveReminderModel(
          doseLogId: doseLogId,
          notificationId: doseLogId,
          nextAlarmAt: nextAlarmAt,
          isActive: true,
        ).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Marks a dose as Due and ensures an ActiveReminder exists.
  Future<void> markDue(int doseLogId, DateTime nextRepeatAt) async {
    final db = await _db;
    final nowIso = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'DoseLogs',
        {
          'status': DoseStatus.due.name,
          'updated_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [doseLogId],
      );
      await txn.insert(
        'ActiveReminders',
        ActiveReminderModel(
          doseLogId: doseLogId,
          notificationId: doseLogId,
          nextAlarmAt: nextRepeatAt,
          isActive: true,
        ).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> upsertActiveReminder(ActiveReminderModel reminder) async {
    final db = await _db;
    await db.insert(
      'ActiveReminders',
      reminder.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ActiveReminderModel>> getActiveReminders() async {
    final db = await _db;
    final rows = await db.query(
      'ActiveReminders',
      where: 'is_active = 1',
      orderBy: 'next_alarm_at ASC',
    );
    return rows.map(ActiveReminderModel.fromMap).toList();
  }

  Future<void> deactivateReminder(int doseLogId) async {
    final db = await _db;
    await db.update(
      'ActiveReminders',
      {'is_active': 0},
      where: 'dose_log_id = ?',
      whereArgs: [doseLogId],
    );
  }

  /// Marks unconfirmed doses from previous days (before [startOfToday])
  /// that are no longer actively repeating as Missed.
  Future<int> markPreviousDaysUnconfirmedAsMissed(DateTime startOfToday) async {
    final db = await _db;
    final nowIso = DateTime.now().toIso8601String();
    return db.rawUpdate(
      '''
      UPDATE DoseLogs
      SET status = ?, updated_at = ?
      WHERE scheduled_at < ?
        AND status IN ('scheduled', 'due', 'snoozed')
        AND id NOT IN (SELECT dose_log_id FROM ActiveReminders WHERE is_active = 1)
      ''',
      [DoseStatus.missed.name, nowIso, startOfToday.toIso8601String()],
    );
  }
}
