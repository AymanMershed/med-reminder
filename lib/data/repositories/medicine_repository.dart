import 'package:sqflite/sqflite.dart';
import '../databases/app_database.dart';
import '../models/medicine_model.dart';

/// Repository for `Medicines` table operations.
class MedicineRepository {
  final AppDatabase _appDatabase;

  MedicineRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<Database> get _db => _appDatabase.database;

  Future<int> insert(MedicineModel medicine) async {
    final db = await _db;
    return db.insert('Medicines', medicine.toMap());
  }

  Future<int> update(MedicineModel medicine) async {
    final db = await _db;
    return db.update(
      'Medicines',
      medicine.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [medicine.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _db;
    return db.delete('Medicines', where: 'id = ?', whereArgs: [id]);
  }

  Future<MedicineModel?> getById(int id) async {
    final db = await _db;
    final rows = await db.query(
      'Medicines',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MedicineModel.fromMap(rows.first);
  }

  Future<List<MedicineModel>> getAll({bool? isActive, String? query}) async {
    final db = await _db;
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (isActive != null) {
      whereClauses.add('is_active = ?');
      whereArgs.add(isActive ? 1 : 0);
    }

    if (query != null && query.trim().isNotEmpty) {
      whereClauses.add('(name LIKE ? OR generic_name LIKE ?)');
      final pattern = '%${query.trim()}%';
      whereArgs.addAll([pattern, pattern]);
    }

    final rows = await db.query(
      'Medicines',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'is_active DESC, name ASC',
    );
    return rows.map(MedicineModel.fromMap).toList();
  }

  Future<List<MedicineModel>> getLowStockMedicines() async {
    final db = await _db;
    final rows = await db.query(
      'Medicines',
      where: 'is_active = 1 AND stock_quantity <= stock_threshold',
      orderBy: 'stock_quantity ASC',
    );
    return rows.map(MedicineModel.fromMap).toList();
  }

  /// Decrements stock safely (never below 0) inside a transaction.
  Future<void> decrementStock(int medicineId, double amount) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'Medicines',
        columns: ['stock_quantity'],
        where: 'id = ?',
        whereArgs: [medicineId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final current = (rows.first['stock_quantity'] as num?)?.toDouble() ?? 0;
      final next = (current - amount).clamp(0.0, double.infinity);
      await txn.update(
        'Medicines',
        {
          'stock_quantity': next,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [medicineId],
      );
    });
  }

  Future<void> setActive(int id, bool active) async {
    final db = await _db;
    await db.update(
      'Medicines',
      {
        'is_active': active ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
