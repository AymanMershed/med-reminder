import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../controllers/history_controller.dart';
import '../../data/models/dose_log_model.dart';
import '../../utils/date_time_utils.dart';
import '../../widgets/cards/dose_card.dart';
import '../../widgets/common/empty_state_widget.dart';

/// Displays complete dose history with date range, medicine, and status filters.
class HistoryView extends GetView<HistoryController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('history_title'.tr),
        actions: [
          IconButton(
            tooltip: 'statistics'.tr,
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => Get.toNamed(AppRoutes.statistics),
          ),
        ],
      ),
      body: Column(
        children: [
          // Range Filter Chips
          Obx(() {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  _RangeChip(
                    label: 'filter_today'.tr,
                    selected:
                        controller.rangeFilter.value == HistoryRangeFilter.today,
                    onTap: () =>
                        controller.setRangeFilter(HistoryRangeFilter.today),
                  ),
                  const SizedBox(width: 8),
                  _RangeChip(
                    label: 'filter_week'.tr,
                    selected:
                        controller.rangeFilter.value == HistoryRangeFilter.week,
                    onTap: () =>
                        controller.setRangeFilter(HistoryRangeFilter.week),
                  ),
                  const SizedBox(width: 8),
                  _RangeChip(
                    label: 'filter_month'.tr,
                    selected:
                        controller.rangeFilter.value == HistoryRangeFilter.month,
                    onTap: () =>
                        controller.setRangeFilter(HistoryRangeFilter.month),
                  ),
                  const SizedBox(width: 8),
                  _RangeChip(
                    label: 'filter_custom'.tr,
                    selected: controller.rangeFilter.value ==
                        HistoryRangeFilter.custom,
                    onTap: () async {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        controller.setCustomRange(picked.start, picked.end);
                      }
                    },
                  ),
                ],
              ),
            );
          }),

          // Medicine & Status Dropdown Filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Obx(() {
              return Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: controller.selectedMedicineId.value,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text('all_medicines'.tr),
                        ),
                        ...controller.allMedicines.map(
                          (m) => DropdownMenuItem<int?>(
                            value: m.id,
                            child: Text(
                              m.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: controller.setMedicineFilter,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<DoseStatus?>(
                      initialValue: controller.selectedStatus.value,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        DropdownMenuItem<DoseStatus?>(
                          value: null,
                          child: Text('all_statuses'.tr),
                        ),
                        ...DoseStatus.values.map(
                          (s) => DropdownMenuItem<DoseStatus?>(
                            value: s,
                            child: Text(s.translationKey.tr),
                          ),
                        ),
                      ],
                      onChanged: controller.setStatusFilter,
                    ),
                  ),
                ],
              );
            }),
          ),

          const SizedBox(height: 6),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.historyLogs.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.history_rounded,
                  title: 'no_history'.tr,
                  description: '',
                );
              }

              return RefreshIndicator(
                onRefresh: controller.loadHistory,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: controller.historyLogs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final log = controller.historyLogs[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index == 0 ||
                            DateTimeUtils.dateKey(log.scheduledAt) !=
                                DateTimeUtils.dateKey(
                                  controller.historyLogs[index - 1].scheduledAt,
                                ))
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 6),
                            child: Text(
                              DateTimeUtils.formatFullDate(log.scheduledAt),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        DoseCard(dose: log),
                      ],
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

class _RangeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
