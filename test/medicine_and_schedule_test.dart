import 'package:dawa/data/databases/app_database.dart';
import 'package:dawa/data/models/active_reminder_model.dart';
import 'package:dawa/data/models/dose_log_model.dart';
import 'package:dawa/data/models/medicine_model.dart';
import 'package:dawa/data/models/schedule_model.dart';
import 'package:dawa/data/repositories/dose_log_repository.dart';
import 'package:dawa/data/repositories/medicine_repository.dart';
import 'package:dawa/data/repositories/schedule_repository.dart';
import 'package:dawa/data/repositories/settings_repository.dart';
import 'package:dawa/services/alarm_service.dart';
import 'package:dawa/services/audio_service.dart';
import 'package:dawa/services/medicine_service.dart';
import 'package:dawa/services/notification_service.dart';
import 'package:dawa/services/scheduler_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Database db;
  late MedicineRepository medicineRepo;
  late ScheduleRepository scheduleRepo;
  late DoseLogRepository doseLogRepo;
  late SettingsRepository settingsRepo;
  late SchedulerService schedulerService;
  late MedicineService medicineService;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: AppDatabase.createTables,
      ),
    );
    AppDatabase.instance.setTestDatabase(db);

    medicineRepo = MedicineRepository();
    scheduleRepo = ScheduleRepository();
    doseLogRepo = DoseLogRepository();
    settingsRepo = SettingsRepository();

    final alarmService = AlarmService();
    final audioService = AudioService();
    final notificationService = NotificationService();

    schedulerService = SchedulerService(
      medicineRepo: medicineRepo,
      scheduleRepo: scheduleRepo,
      doseLogRepo: doseLogRepo,
      alarmService: alarmService,
    );

    medicineService = MedicineService(
      medicineRepo: medicineRepo,
      scheduleRepo: scheduleRepo,
      doseLogRepo: doseLogRepo,
      schedulerService: schedulerService,
      alarmService: alarmService,
      audioService: audioService,
      notificationService: notificationService,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('1. Add, edit, search, and delete medicine preserves past history', () async {
    final now = DateTime(2026, 12, 2, 7, 0);
    final med = MedicineModel(
      name: 'Panadol Extra',
      genericName: 'Paracetamol',
      form: MedicineForm.tablet,
      dosage: 2,
      dosageUnit: 'tablet',
      startDate: now,
      stockQuantity: 20,
      stockThreshold: 5,
    );
    final sched = MedicineScheduleModel(
      medicineId: 0,
      scheduleType: ScheduleType.once,
      times: [ScheduleTimeModel(scheduleId: 0, time: '08:00', dosageAmount: 2)],
    );

    final id = await medicineService.saveMedicineWithSchedule(
      medicine: med,
      schedule: sched,
    );
    expect(id, greaterThan(0));

    final searched = await medicineRepo.getAll(query: 'Panadol');
    expect(searched.length, 1);
    expect(searched.first.name, 'Panadol Extra');

    // Edit medicine
    final updatedMed = searched.first.copyWith(name: 'Panadol Advance');
    await medicineService.saveMedicineWithSchedule(
      medicine: updatedMed,
      schedule: sched.copyWith(medicineId: id),
    );
    final afterEdit = await medicineRepo.getById(id);
    expect(afterEdit?.name, 'Panadol Advance');

    // Log a past taken dose before deleting
    final pastDoseId = await doseLogRepo.insertOrIgnore(
      DoseLogModel(
        medicineId: id,
        medicineName: 'Panadol Advance',
        dosageAmount: 2,
        dosageUnit: 'tablet',
        scheduledAt: DateTime(2026, 12, 1, 8, 0),
        takenAt: DateTime(2026, 12, 1, 8, 5),
        status: DoseStatus.taken,
      ),
    );
    expect(pastDoseId, greaterThan(0));

    // Delete medicine -> past taken log must remain!
    await medicineService.deleteMedicine(id);
    expect(await medicineRepo.getById(id), isNull);

    final history = await doseLogRepo.getHistory(medicineId: id);
    expect(history.any((d) => d.id == pastDoseId && d.status == DoseStatus.taken), isTrue);
  });

  test('2. Dose generation prevents duplicates and handles intervalHours', () async {
    final start = DateTime(2026, 12, 2, 8, 0);
    final med = MedicineModel(
      name: 'Amoxicillin',
      form: MedicineForm.capsule,
      dosage: 1,
      dosageUnit: 'capsule',
      startDate: start,
      stockQuantity: 15,
    );
    final medId = await medicineRepo.insert(med);
    final savedMed = med.copyWith(id: medId);

    final sched = MedicineScheduleModel(
      medicineId: medId,
      scheduleType: ScheduleType.intervalHours,
      intervalHours: 8,
      times: [ScheduleTimeModel(scheduleId: 0, time: '08:00', dosageAmount: 1)],
    );
    await scheduleRepo.saveScheduleForMedicine(sched);

    final firstRun = await schedulerService.generateAndScheduleForMedicine(
      savedMed,
      sched,
      horizonDays: 1,
      referenceNow: start,
    );
    expect(firstRun.length, greaterThanOrEqualTo(4));

    // Re-running generation must NOT create duplicate rows
    await schedulerService.generateAndScheduleForMedicine(
      savedMed,
      sched,
      horizonDays: 1,
      referenceNow: start,
    );
    final allLogs = await doseLogRepo.getHistory(medicineId: medId);
    final uniqueTimestamps = allLogs.map((e) => e.scheduledAt.toIso8601String()).toSet();
    expect(uniqueTimestamps.length, allLogs.length);
  });

  test('3. Confirming one dose does not affect another medicine at same time & updates stock', () async {
    final now = DateTime(2026, 12, 2, 8, 0);
    final medAId = await medicineRepo.insert(MedicineModel(
      name: 'Med A',
      form: MedicineForm.tablet,
      dosage: 2,
      dosageUnit: 'tablet',
      startDate: now,
      stockQuantity: 10,
    ));
    final medBId = await medicineRepo.insert(MedicineModel(
      name: 'Med B',
      form: MedicineForm.capsule,
      dosage: 1,
      dosageUnit: 'capsule',
      startDate: now,
      stockQuantity: 10,
    ));

    final doseAId = await doseLogRepo.insertOrIgnore(DoseLogModel(
      medicineId: medAId,
      medicineName: 'Med A',
      dosageAmount: 2,
      dosageUnit: 'tablet',
      scheduledAt: now,
    ));
    final doseBId = await doseLogRepo.insertOrIgnore(DoseLogModel(
      medicineId: medBId,
      medicineName: 'Med B',
      dosageAmount: 1,
      dosageUnit: 'capsule',
      scheduledAt: now,
    ));

    await doseLogRepo.markDue(doseAId, now.add(const Duration(minutes: 5)));
    await doseLogRepo.markDue(doseBId, now.add(const Duration(minutes: 5)));

    final doseA = (await doseLogRepo.getById(doseAId))!;
    await medicineService.confirmDoseTaken(doseA);

    final updatedA = await doseLogRepo.getById(doseAId);
    final updatedB = await doseLogRepo.getById(doseBId);
    final medA = await medicineRepo.getById(medAId);
    final medB = await medicineRepo.getById(medBId);

    expect(updatedA?.status, DoseStatus.taken);
    expect(updatedA?.takenAt, isNotNull);
    expect(updatedB?.status, DoseStatus.due); // Untouched!
    expect(medA?.stockQuantity, 8); // 10 - 2
    expect(medB?.stockQuantity, 10); // Untouched!
  });

  test('4. Snooze increments count, sets active reminder, and does NOT deduct stock', () async {
    final now = DateTime(2026, 12, 2, 8, 0);
    final medId = await medicineRepo.insert(MedicineModel(
      name: 'Vitamin D',
      form: MedicineForm.drops,
      dosage: 3,
      dosageUnit: 'drop',
      startDate: now,
      stockQuantity: 30,
    ));

    final doseId = await doseLogRepo.insertOrIgnore(DoseLogModel(
      medicineId: medId,
      medicineName: 'Vitamin D',
      dosageAmount: 3,
      dosageUnit: 'drop',
      scheduledAt: now,
    ));

    final dose = (await doseLogRepo.getById(doseId))!;
    await medicineService.snoozeDose(dose, minutes: 5);

    final afterSnooze = await doseLogRepo.getById(doseId);
    final reminders = await doseLogRepo.getActiveReminders();
    final med = await medicineRepo.getById(medId);

    expect(afterSnooze?.status, DoseStatus.snoozed);
    expect(afterSnooze?.snoozeCount, 1);
    expect(reminders.any((r) => r.doseLogId == doseId && r.isActive), isTrue);
    expect(med?.stockQuantity, 30); // Not deducted on snooze
  });

  test('5. JSON Backup export and import restores full state', () async {
    final medId = await medicineRepo.insert(MedicineModel(
      name: 'Omega 3',
      form: MedicineForm.capsule,
      dosage: 1,
      dosageUnit: 'capsule',
      startDate: DateTime(2026, 12, 2),
      stockQuantity: 60,
    ));
    await doseLogRepo.upsertActiveReminder(
      ActiveReminderModel(
        doseLogId: await doseLogRepo.insertOrIgnore(
          DoseLogModel(
            medicineId: medId,
            medicineName: 'Omega 3',
            dosageAmount: 1,
            dosageUnit: 'capsule',
            scheduledAt: DateTime(2026, 12, 2, 9, 0),
          ),
        ),
        notificationId: 1,
        nextAlarmAt: DateTime(2026, 12, 2, 9, 5),
      ),
    );

    final backupJson = await settingsRepo.exportAllToJson();
    await medicineRepo.delete(medId);
    expect(await medicineRepo.getAll(), isEmpty);

    await settingsRepo.importAllFromJson(backupJson);
    final restored = await medicineRepo.getAll();
    expect(restored.length, 1);
    expect(restored.first.name, 'Omega 3');
  });
}
