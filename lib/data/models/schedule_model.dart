/// Supported schedule types for medication reminders.
enum ScheduleType {
  once,
  twice,
  threeTimes,
  fourTimes,
  customCount,
  intervalHours,
  specificDays,
  customTimes;

  String get translationKey {
    switch (this) {
      case ScheduleType.once:
        return 'sched_once';
      case ScheduleType.twice:
        return 'sched_twice';
      case ScheduleType.threeTimes:
        return 'sched_three';
      case ScheduleType.fourTimes:
        return 'sched_four';
      case ScheduleType.customCount:
        return 'sched_custom_count';
      case ScheduleType.intervalHours:
        return 'sched_interval';
      case ScheduleType.specificDays:
        return 'sched_specific_days';
      case ScheduleType.customTimes:
        return 'sched_custom_times';
    }
  }

  static ScheduleType fromString(String? value) {
    return ScheduleType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ScheduleType.once,
    );
  }
}

/// Represents a schedule rule in `MedicineSchedules`.
class MedicineScheduleModel {
  final int? id;
  final int medicineId;
  final ScheduleType scheduleType;
  final int? intervalHours;
  final List<int> daysOfWeek; // 1 = Monday .. 7 = Sunday (DateTime.weekday)
  final DateTime createdAt;
  final List<ScheduleTimeModel> times;

  MedicineScheduleModel({
    this.id,
    required this.medicineId,
    required this.scheduleType,
    this.intervalHours,
    this.daysOfWeek = const [1, 2, 3, 4, 5, 6, 7],
    DateTime? createdAt,
    this.times = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'medicine_id': medicineId,
      'schedule_type': scheduleType.name,
      'interval_hours': intervalHours,
      'days_of_week': daysOfWeek.join(','),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory MedicineScheduleModel.fromMap(
    Map<String, dynamic> map, {
    List<ScheduleTimeModel> times = const [],
  }) {
    final daysStr = map['days_of_week'] as String?;
    final parsedDays = (daysStr != null && daysStr.isNotEmpty)
        ? daysStr.split(',').map((e) => int.tryParse(e) ?? 1).toList()
        : [1, 2, 3, 4, 5, 6, 7];

    return MedicineScheduleModel(
      id: map['id'] as int?,
      medicineId: map['medicine_id'] as int,
      scheduleType: ScheduleType.fromString(map['schedule_type'] as String?),
      intervalHours: map['interval_hours'] as int?,
      daysOfWeek: parsedDays,
      createdAt: DateTime.parse(map['created_at'] as String),
      times: times,
    );
  }

  MedicineScheduleModel copyWith({
    int? id,
    int? medicineId,
    ScheduleType? scheduleType,
    int? intervalHours,
    List<int>? daysOfWeek,
    DateTime? createdAt,
    List<ScheduleTimeModel>? times,
  }) {
    return MedicineScheduleModel(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      scheduleType: scheduleType ?? this.scheduleType,
      intervalHours: intervalHours ?? this.intervalHours,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      createdAt: createdAt ?? this.createdAt,
      times: times ?? this.times,
    );
  }
}

/// Represents a specific time-of-day entry in `ScheduleTimes`.
class ScheduleTimeModel {
  final int? id;
  final int scheduleId;
  final String time; // "HH:mm"
  final double dosageAmount;

  ScheduleTimeModel({
    this.id,
    required this.scheduleId,
    required this.time,
    this.dosageAmount = 1.0,
  });

  int get hour => int.parse(time.split(':')[0]);
  int get minute => int.parse(time.split(':')[1]);

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'schedule_id': scheduleId,
      'time': time,
      'dosage_amount': dosageAmount,
    };
  }

  factory ScheduleTimeModel.fromMap(Map<String, dynamic> map) {
    return ScheduleTimeModel(
      id: map['id'] as int?,
      scheduleId: map['schedule_id'] as int,
      time: map['time'] as String,
      dosageAmount: (map['dosage_amount'] as num?)?.toDouble() ?? 1.0,
    );
  }
}
