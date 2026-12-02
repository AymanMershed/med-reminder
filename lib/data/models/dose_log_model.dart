import 'package:flutter/material.dart';
import '../../app/constants/app_colors.dart';
import 'medicine_model.dart';

/// Lifecycle states of a scheduled medication dose.
enum DoseStatus {
  scheduled,
  due,
  snoozed,
  taken,
  missed;

  String get translationKey => 'status_$name';

  Color get color {
    switch (this) {
      case DoseStatus.scheduled:
        return AppColors.primaryLight;
      case DoseStatus.due:
        return AppColors.warning;
      case DoseStatus.snoozed:
        return AppColors.warning;
      case DoseStatus.taken:
        return AppColors.success;
      case DoseStatus.missed:
        return AppColors.danger;
    }
  }

  IconData get icon {
    switch (this) {
      case DoseStatus.scheduled:
        return Icons.schedule_rounded;
      case DoseStatus.due:
        return Icons.notifications_active_rounded;
      case DoseStatus.snoozed:
        return Icons.snooze_rounded;
      case DoseStatus.taken:
        return Icons.check_circle_rounded;
      case DoseStatus.missed:
        return Icons.cancel_rounded;
    }
  }

  static DoseStatus fromString(String? value) {
    return DoseStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DoseStatus.scheduled,
    );
  }
}

/// Represents a dose occurrence in `DoseLogs`.
/// Snapshot fields (`medicineName`, `dosageAmount`, `dosageUnit`, `medicineForm`)
/// preserve history even if the parent medicine is later edited or deleted.
class DoseLogModel {
  final int? id;
  final int medicineId;
  final String medicineName;
  final double dosageAmount;
  final String dosageUnit;
  final MedicineForm medicineForm;
  final DateTime scheduledAt;
  final DateTime? takenAt;
  final DoseStatus status;
  final int snoozeCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  DoseLogModel({
    this.id,
    required this.medicineId,
    required this.medicineName,
    required this.dosageAmount,
    required this.dosageUnit,
    this.medicineForm = MedicineForm.tablet,
    required this.scheduledAt,
    this.takenAt,
    this.status = DoseStatus.scheduled,
    this.snoozeCount = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String get formattedDosage {
    final doseStr = dosageAmount == dosageAmount.roundToDouble()
        ? dosageAmount.toInt().toString()
        : dosageAmount.toString();
    return '$doseStr $dosageUnit';
  }

  bool get isPending =>
      status == DoseStatus.scheduled ||
      status == DoseStatus.due ||
      status == DoseStatus.snoozed;

  bool get isLate =>
      isPending && DateTime.now().isAfter(scheduledAt.add(const Duration(minutes: 1)));

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'medicine_id': medicineId,
      'medicine_name': medicineName,
      'dosage_amount': dosageAmount,
      'dosage_unit': dosageUnit,
      'medicine_form': medicineForm.name,
      'scheduled_at': scheduledAt.toIso8601String(),
      'taken_at': takenAt?.toIso8601String(),
      'status': status.name,
      'snooze_count': snoozeCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory DoseLogModel.fromMap(Map<String, dynamic> map) {
    return DoseLogModel(
      id: map['id'] as int?,
      medicineId: map['medicine_id'] as int,
      medicineName: (map['medicine_name'] as String?) ?? '',
      dosageAmount: (map['dosage_amount'] as num?)?.toDouble() ?? 1.0,
      dosageUnit: (map['dosage_unit'] as String?) ?? '',
      medicineForm: MedicineForm.fromString(map['medicine_form'] as String?),
      scheduledAt: DateTime.parse(map['scheduled_at'] as String),
      takenAt: map['taken_at'] != null
          ? DateTime.parse(map['taken_at'] as String)
          : null,
      status: DoseStatus.fromString(map['status'] as String?),
      snoozeCount: map['snooze_count'] as int? ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  DoseLogModel copyWith({
    int? id,
    int? medicineId,
    String? medicineName,
    double? dosageAmount,
    String? dosageUnit,
    MedicineForm? medicineForm,
    DateTime? scheduledAt,
    DateTime? takenAt,
    DoseStatus? status,
    int? snoozeCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DoseLogModel(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      medicineName: medicineName ?? this.medicineName,
      dosageAmount: dosageAmount ?? this.dosageAmount,
      dosageUnit: dosageUnit ?? this.dosageUnit,
      medicineForm: medicineForm ?? this.medicineForm,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      takenAt: takenAt ?? this.takenAt,
      status: status ?? this.status,
      snoozeCount: snoozeCount ?? this.snoozeCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
