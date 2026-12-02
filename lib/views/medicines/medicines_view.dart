import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../app/routes/app_routes.dart';
import '../../controllers/medicine_controller.dart';
import '../../data/models/medicine_model.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state_widget.dart';

/// Displays the user's medicines with search and active/paused filtering.
class MedicinesView extends GetView<MedicineController> {
  const MedicinesView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: Text('my_medicines'.tr),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed(AppRoutes.medicineForm),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              onChanged: controller.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'search_medicines'.tr,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Obx(() {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'filter_all'.tr,
                    selected: controller.filter.value == MedicineFilter.all,
                    onTap: () => controller.setFilter(MedicineFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'filter_active'.tr,
                    selected: controller.filter.value == MedicineFilter.active,
                    onTap: () => controller.setFilter(MedicineFilter.active),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'filter_inactive'.tr,
                    selected: controller.filter.value == MedicineFilter.inactive,
                    onTap: () => controller.setFilter(MedicineFilter.inactive),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.medicines.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.medication_outlined,
                  title: 'no_medicines_title'.tr,
                  description: 'no_medicines_desc'.tr,
                  actionLabel: 'add_medicine'.tr,
                  onAction: () => Get.toNamed(AppRoutes.medicineForm),
                );
              }

              return RefreshIndicator(
                onRefresh: controller.loadMedicines,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: controller.medicines.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final med = controller.medicines[index];
                    return _MedicineListItem(
                      medicine: med,
                      onTap: () => Get.toNamed(
                        AppRoutes.medicineDetail,
                        arguments: med.id,
                      ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primarySoft(isDark),
      labelStyle: TextStyle(
        color: selected ? primary : Theme.of(context).textTheme.bodyMedium?.color,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected ? primary : Theme.of(context).dividerColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _MedicineListItem extends StatelessWidget {
  final MedicineModel medicine;
  final VoidCallback onTap;

  const _MedicineListItem({
    required this.medicine,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.primarySoft(isDark),
              borderRadius: BorderRadius.circular(16),
              image: medicine.imagePath != null &&
                      File(medicine.imagePath!).existsSync()
                  ? DecorationImage(
                      image: FileImage(File(medicine.imagePath!)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: medicine.imagePath == null ||
                    !File(medicine.imagePath!).existsSync()
                ? Icon(medicine.form.icon, color: primary, size: 28)
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine.name,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (medicine.genericName != null &&
                    medicine.genericName!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    medicine.genericName!,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '${medicine.formattedDosage} • ${medicine.form.translationKey.tr}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: medicine.isActive
                      ? AppColors.successSoft(isDark)
                      : Theme.of(context).dividerColor.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  medicine.isActive ? 'active'.tr : 'inactive'.tr,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: medicine.isActive
                        ? AppColors.success
                        : Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ),
              if (medicine.isLowStock || medicine.isOutOfStock) ...[
                const SizedBox(height: 6),
                Icon(
                  Icons.inventory_2_rounded,
                  size: 16,
                  color: medicine.isOutOfStock
                      ? AppColors.danger
                      : AppColors.warning,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
