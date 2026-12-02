import 'package:get/get.dart';
import '../data/databases/app_database.dart';

/// Service responsible for SQLite database lifecycle and initialization.
class DatabaseService extends GetxService {
  Future<DatabaseService> init() async {
    await AppDatabase.instance.database;
    return this;
  }

  Future<void> close() async {
    await AppDatabase.instance.close();
  }
}
