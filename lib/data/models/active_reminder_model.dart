/// Represents an active repeating alarm entry in `ActiveReminders`.
class ActiveReminderModel {
  final int? id;
  final int doseLogId;
  final int notificationId;
  final DateTime nextAlarmAt;
  final bool isActive;

  ActiveReminderModel({
    this.id,
    required this.doseLogId,
    required this.notificationId,
    required this.nextAlarmAt,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'dose_log_id': doseLogId,
      'notification_id': notificationId,
      'next_alarm_at': nextAlarmAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  factory ActiveReminderModel.fromMap(Map<String, dynamic> map) {
    return ActiveReminderModel(
      id: map['id'] as int?,
      doseLogId: map['dose_log_id'] as int,
      notificationId: map['notification_id'] as int,
      nextAlarmAt: DateTime.parse(map['next_alarm_at'] as String),
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }
}
