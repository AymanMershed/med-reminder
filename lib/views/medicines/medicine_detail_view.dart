import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../app/routes/app_routes.dart';
import '../../controllers/medicine_controller.dart';
import '../../data/models/medicine_model.dart';
import '../../data/models/schedule_model.dart';
import '../../data/repositories/medicine_repository.dart';
import '../../utils/date_time_utils.dart';
import '../../widgets/common/app_card.dart';

/// Displays full details of a medicine, its schedule, stock, and actions.
class MedicineDetailView extends StatefulWidget {
  const MedicineDetailView({super.key});

  @override
  State<MedicineDetailView> createState() => _MedicineDetailViewState();
}

class _MedicineDetailViewState extends State<MedicineDetailView> {
  final MedicineController _controller = Get.find<MedicineController>();
  final MedicineRepository _medicineRepo = MedicineRepository();

  MedicineModel? _medicine;
  MedicineScheduleModel? _schedule;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = Get.arguments as int?;
    if (id == null) {
      setState(() => _loading = false);
      return;
    }
    final med = await _medicineRepo.getById(id);
    final sched = await _controller.getScheduleForMedicine(id);
    if (mounted) {
      setState(() {
        _medicine = med;
        _schedule = sched;
        _loading = false;
      });
    }
  }

  Future<void> _confirmDelete() async {
    final med = _medicine;
    if (med == null || med.id == null) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('delete_medicine'.tr),
        content: Text(
          'delete_medicine_confirm'.trParams({'name': med.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: Text('delete'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _controller.deleteMedicine(med.id!);
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: Text('medicine_details'.tr),
        actions: [
          if (_medicine != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              onPressed: () async {
                await Get.toNamed(
                  AppRoutes.medicineForm,
                  arguments: _medicine!.id,
                );
                _load();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger),
              onPressed: _confirmDelete,
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _medicine == null
              ? Center(child: Text('error_generic'.tr))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft(isDark),
                              borderRadius: BorderRadius.circular(20),
                              image: _medicine!.imagePath != null &&
                                      File(_medicine!.imagePath!).existsSync()
                                  ? DecorationImage(
                                      image: FileImage(
                                          File(_medicine!.imagePath!)),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _medicine!.imagePath == null ||
                                    !File(_medicine!.imagePath!).existsSync()
                                ? Icon(_medicine!.form.icon,
                                    size: 36, color: primary)
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _medicine!.name,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                if (_medicine!.genericName != null &&
                                    _medicine!.genericName!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _medicine!.genericName!,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  '${_medicine!.formattedDosage} • ${_medicine!.form.translationKey.tr}',
                                  style: TextStyle(
                                    color: primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'toggle_active'.tr,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Switch(
                            value: _medicine!.isActive,
                            onChanged: (_) async {
                              await _controller.toggleActive(_medicine!);
                              _load();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_schedule != null)
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'schedule_info'.tr,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'schedule_type'.tr,
                              value: _schedule!.scheduleType.translationKey.tr,
                            ),
                            if (_schedule!.intervalHours != null)
                              _DetailRow(
                                label: 'interval_hours'.tr,
                                value: '${_schedule!.intervalHours} h',
                              ),
                            _DetailRow(
                              label: 'start_date'.tr,
                              value:
                                  DateTimeUtils.formatDate(_medicine!.startDate),
                            ),
                            _DetailRow(
                              label: 'end_date'.tr,
                              value: _medicine!.endDate != null
                                  ? DateTimeUtils.formatDate(
                                      _medicine!.endDate!)
                                  : 'open_ended'.tr,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _schedule!.times.map((t) {
                                return Chip(
                                  label: Text(t.time),
                                  avatar: const Icon(Icons.access_time_rounded,
                                      size: 16),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'stock_info'.tr,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          _DetailRow(
                            label: 'stock_quantity'.tr,
                            value:
                                '${_medicine!.stockQuantity} ${_medicine!.dosageUnit}',
                          ),
                          _DetailRow(
                            label: 'stock_threshold'.tr,
                            value:
                                '${_medicine!.stockThreshold} ${_medicine!.dosageUnit}',
                          ),
                        ],
                      ),
                    ),
                    if ((_medicine!.instructions?.isNotEmpty ?? false) ||
                        (_medicine!.notes?.isNotEmpty ?? false)) ...[
                      const SizedBox(height: 14),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'dosage_info'.tr,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            if (_medicine!.instructions?.isNotEmpty ?? false)
                              _DetailRow(
                                label: 'instructions'.tr,
                                value: _medicine!.instructions!,
                              ),
                            if (_medicine!.notes?.isNotEmpty ?? false)
                              _DetailRow(
                                label: 'notes'.tr,
                                value: _medicine!.notes!,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
