import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../app/constants/app_constants.dart';

/// Manages SQLite database initialization, schema creation, and migrations.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  /// Allows injecting a test database (e.g. in-memory sqflite_common_ffi).
  void setTestDatabase(Database db) {
    _database = db;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.databaseName);
    return openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createTables,
      onUpgrade: onUpgrade,
    );
  }

  static Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS Medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        generic_name TEXT,
        image_path TEXT,
        form TEXT NOT NULL,
        dosage REAL NOT NULL,
        dosage_unit TEXT NOT NULL,
        instructions TEXT,
        notes TEXT,
        start_date TEXT NOT NULL,
        end_date TEXT,
        stock_quantity REAL NOT NULL DEFAULT 0,
        stock_threshold REAL NOT NULL DEFAULT 5,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS MedicineSchedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        schedule_type TEXT NOT NULL,
        interval_hours INTEGER,
        days_of_week TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (medicine_id) REFERENCES Medicines (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ScheduleTimes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        schedule_id INTEGER NOT NULL,
        time TEXT NOT NULL,
        dosage_amount REAL NOT NULL DEFAULT 1.0,
        FOREIGN KEY (schedule_id) REFERENCES MedicineSchedules (id) ON DELETE CASCADE
      )
    ''');

    // Note: No ON DELETE CASCADE on medicine_id so dose history is preserved
    // even when a medicine is deleted.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS DoseLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        medicine_name TEXT NOT NULL DEFAULT '',
        dosage_amount REAL NOT NULL DEFAULT 1.0,
        dosage_unit TEXT NOT NULL DEFAULT '',
        medicine_form TEXT NOT NULL DEFAULT 'tablet',
        scheduled_at TEXT NOT NULL,
        taken_at TEXT,
        status TEXT NOT NULL,
        snooze_count INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ActiveReminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        dose_log_id INTEGER NOT NULL UNIQUE,
        notification_id INTEGER NOT NULL,
        next_alarm_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (dose_log_id) REFERENCES DoseLogs (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS AppSettings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        setting_key TEXT NOT NULL UNIQUE,
        setting_value TEXT NOT NULL
      )
    ''');

    // Indexes for query performance and duplicate prevention
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_medicines_active ON Medicines (is_active)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_schedules_medicine ON MedicineSchedules (medicine_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_schedule_times_schedule ON ScheduleTimes (schedule_id)',
    );
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_dose_logs_unique ON DoseLogs (medicine_id, scheduled_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_dose_logs_scheduled ON DoseLogs (scheduled_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_dose_logs_status ON DoseLogs (status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_active_reminders_active ON ActiveReminders (is_active, next_alarm_at)',
    );
  }

  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future schema migrations go here sequentially by version.
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
