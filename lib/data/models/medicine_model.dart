import 'package:flutter/material.dart';

/// Supported medication forms.
enum MedicineForm {
  tablet,
  capsule,
  syrup,
  injection,
  drops,
  cream,
  spray,
  other;

  String get translationKey => 'form_$name';

  IconData get icon {
    switch (this) {
      case MedicineForm.tablet:
        return Icons.medication_rounded;
      case MedicineForm.capsule:
        return Icons.medication_liquid_rounded;
      case MedicineForm.syrup:
        return Icons.local_drink_rounded;
      case MedicineForm.injection:
        return Icons.vaccines_rounded;
      case MedicineForm.drops:
        return Icons.water_drop_rounded;
      case MedicineForm.cream:
        return Icons.healing_rounded;
      case MedicineForm.spray:
        return Icons.air_rounded;
      case MedicineForm.other:
        return Icons.medical_services_rounded;
    }
  }

  static MedicineForm fromString(String? value) {
    return MedicineForm.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MedicineForm.tablet,
    );
  }
}

/// Represents a medication record in the `Medicines` table.
class MedicineModel {
  final int? id;
  final String name;
  final String? genericName;
  final String? imagePath;
  final MedicineForm form;
  final double dosage;
  final String dosageUnit;
  final String? instructions;
  final String? notes;
  final DateTime startDate;
  final DateTime? endDate;
  final double stockQuantity;
  final double stockThreshold;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  MedicineModel({
    this.id,
    required this.name,
    this.genericName,
    this.imagePath,
    required this.form,
    required this.dosage,
    required this.dosageUnit,
    this.instructions,
    this.notes,
    required this.startDate,
    this.endDate,
    this.stockQuantity = 0,
    this.stockThreshold = 5,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isLowStock => stockQuantity <= stockThreshold && stockQuantity > 0;
  bool get isOutOfStock => stockQuantity <= 0;

  String get formattedDosage {
    final doseStr = dosage == dosage.roundToDouble()
        ? dosage.toInt().toString()
        : dosage.toString();
    return '$doseStr $dosageUnit';
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'generic_name': genericName,
      'image_path': imagePath,
      'form': form.name,
      'dosage': dosage,
      'dosage_unit': dosageUnit,
      'instructions': instructions,
      'notes': notes,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'stock_quantity': stockQuantity,
      'stock_threshold': stockThreshold,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MedicineModel.fromMap(Map<String, dynamic> map) {
    return MedicineModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      genericName: map['generic_name'] as String?,
      imagePath: map['image_path'] as String?,
      form: MedicineForm.fromString(map['form'] as String?),
      dosage: (map['dosage'] as num).toDouble(),
      dosageUnit: map['dosage_unit'] as String,
      instructions: map['instructions'] as String?,
      notes: map['notes'] as String?,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] != null
          ? DateTime.parse(map['end_date'] as String)
          : null,
      stockQuantity: (map['stock_quantity'] as num?)?.toDouble() ?? 0,
      stockThreshold: (map['stock_threshold'] as num?)?.toDouble() ?? 5,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  MedicineModel copyWith({
    int? id,
    String? name,
    String? genericName,
    String? imagePath,
    bool clearImage = false,
    MedicineForm? form,
    double? dosage,
    String? dosageUnit,
    String? instructions,
    String? notes,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    double? stockQuantity,
    double? stockThreshold,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MedicineModel(
      id: id ?? this.id,
      name: name ?? this.name,
      genericName: genericName ?? this.genericName,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      form: form ?? this.form,
      dosage: dosage ?? this.dosage,
      dosageUnit: dosageUnit ?? this.dosageUnit,
      instructions: instructions ?? this.instructions,
      notes: notes ?? this.notes,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      stockQuantity: stockQuantity ?? this.stockQuantity,
      stockThreshold: stockThreshold ?? this.stockThreshold,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
