import 'package:sqflite/sqflite.dart';
import '../databases/app_database.dart';
import '../models/schedule_model.dart';

/// Repository for `MedicineSchedules` and `ScheduleTimes` tables.
class ScheduleRepository {
  final AppDatabase _appDatabase;

  ScheduleRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<Database> get _db => _appDatabase.database;

  /// Replaces any existing schedule for [schedule.medicineId] atomically.
  Future<int> saveScheduleForMedicine(MedicineScheduleModel schedule) async {
    final db = await _db;
    return db.transaction((txn) async {
      await txn.delete(
        'MedicineSchedules',
        where: 'medicine_id = ?',
        whereArgs: [schedule.medicineId],
      );

      final scheduleId = await txn.insert(
        'MedicineSchedules',
        schedule.toMap(),
      );

      for (final time in schedule.times) {
        await txn.insert(
          'ScheduleTimes',
          ScheduleTimeModel(
            scheduleId: scheduleId,
            time: time.time,
            dosageAmount: time.dosageAmount,
          ).toMap(),
        );
      }

      return scheduleId;
    });
  }

  Future<MedicineScheduleModel?> getByMedicineId(int medicineId) async {
    final db = await _db;
    final rows = await db.query(
      'MedicineSchedules',
      where: 'medicine_id = ?',
      whereArgs: [medicineId],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final scheduleId = rows.first['id'] as int;
    final timeRows = await db.query(
      'ScheduleTimes',
      where: 'schedule_id = ?',
      whereArgs: [scheduleId],
      orderBy: 'time ASC',
    );
    final times = timeRows.map(ScheduleTimeModel.fromMap).toList();
    return MedicineScheduleModel.fromMap(rows.first, times: times);
  }

  Future<List<MedicineScheduleModel>> getAllActiveSchedules() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT ms.* FROM MedicineSchedules ms
      INNER JOIN Medicines m ON m.id = ms.medicine_id
      WHERE m.is_active = 1
    ''');

    final result = <MedicineScheduleModel>[];
    for (final row in rows) {
      final scheduleId = row['id'] as int;
      final timeRows = await db.query(
        'ScheduleTimes',
        where: 'schedule_id = ?',
        whereArgs: [scheduleId],
        orderBy: 'time ASC',
      );
      result.add(
        MedicineScheduleModel.fromMap(
          row,
          times: timeRows.map(ScheduleTimeModel.fromMap).toList(),
        ),
      );
    }
    return result;
  }

  Future<void> deleteByMedicineId(int medicineId) async {
    final db = await _db;
    await db.delete(
      'MedicineSchedules',
      where: 'medicine_id = ?',
      whereArgs: [medicineId],
    );
  }
}
