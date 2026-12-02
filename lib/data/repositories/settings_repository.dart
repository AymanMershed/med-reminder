import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../databases/app_database.dart';

/// Repository for `AppSettings` and full database JSON backup/restore.
class SettingsRepository {
  final AppDatabase _appDatabase;

  SettingsRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<Database> get _db => _appDatabase.database;

  Future<String?> getSetting(String key) async {
    final db = await _db;
    final rows = await db.query(
      'AppSettings',
      columns: ['setting_value'],
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['setting_value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _db;
    await db.insert(
      'AppSettings',
      {'setting_key': key, 'setting_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Exports all tables to a JSON string for offline backup.
  Future<String> exportAllToJson() async {
    final db = await _db;
    final medicines = await db.query('Medicines');
    final schedules = await db.query('MedicineSchedules');
    final scheduleTimes = await db.query('ScheduleTimes');
    final doseLogs = await db.query('DoseLogs');
    final activeReminders = await db.query('ActiveReminders');
    final appSettings = await db.query('AppSettings');

    final payload = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'data': {
        'Medicines': medicines,
        'MedicineSchedules': schedules,
        'ScheduleTimes': scheduleTimes,
        'DoseLogs': doseLogs,
        'ActiveReminders': activeReminders,
        'AppSettings': appSettings,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports a JSON backup atomically inside a transaction.
  Future<void> importAllFromJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final data = decoded['data'] as Map<String, dynamic>;

    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('ActiveReminders');
      await txn.delete('DoseLogs');
      await txn.delete('ScheduleTimes');
      await txn.delete('MedicineSchedules');
      await txn.delete('Medicines');
      await txn.delete('AppSettings');

      for (final row in (data['Medicines'] as List<dynamic>? ?? [])) {
        await txn.insert('Medicines', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['MedicineSchedules'] as List<dynamic>? ?? [])) {
        await txn.insert(
          'MedicineSchedules',
          Map<String, dynamic>.from(row as Map),
        );
      }
      for (final row in (data['ScheduleTimes'] as List<dynamic>? ?? [])) {
        await txn.insert('ScheduleTimes', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['DoseLogs'] as List<dynamic>? ?? [])) {
        await txn.insert('DoseLogs', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['ActiveReminders'] as List<dynamic>? ?? [])) {
        await txn.insert(
          'ActiveReminders',
          Map<String, dynamic>.from(row as Map),
        );
      }
      for (final row in (data['AppSettings'] as List<dynamic>? ?? [])) {
        await txn.insert('AppSettings', Map<String, dynamic>.from(row as Map));
      }
    });
  }
}
