import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../controllers/history_controller.dart';
import '../../widgets/common/app_card.dart';

/// Displays adherence percentages, counts, 7-day bar chart, and top medicines.
class StatisticsView extends GetView<HistoryController> {
  const StatisticsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: Text('stats_title'.tr),
      ),
      body: Obx(() {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Adherence Percentages Row
            Row(
              children: [
                Expanded(
                  child: _AdherenceCard(
                    title: 'adherence_daily'.tr,
                    percent: controller.dailyAdherence.value,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AdherenceCard(
                    title: 'adherence_weekly'.tr,
                    percent: controller.weeklyAdherence.value,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AdherenceCard(
                    title: 'adherence_monthly'.tr,
                    percent: controller.monthlyAdherence.value,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Totals Card
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _CountMetric(
                    label: 'total_taken'.tr,
                    value: controller.totalTaken.value,
                    color: AppColors.success,
                  ),
                  _CountMetric(
                    label: 'total_late'.tr,
                    value: controller.totalLate.value,
                    color: AppColors.warning,
                  ),
                  _CountMetric(
                    label: 'total_missed'.tr,
                    value: controller.totalMissed.value,
                    color: AppColors.danger,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 7-Day Chart
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'weekly_chart'.tr,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 190,
                    child: BarChart(
                      BarChartData(
                        maxY: 100,
                        minY: 0,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 34,
                              interval: 50,
                              getTitlesWidget: (v, _) => Text(
                                '${v.toInt()}%',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 ||
                                    idx >= controller.last7DaysRates.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    controller.last7DaysRates[idx].dateLabel,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(
                          controller.last7DaysRates.length,
                          (i) {
                            final item = controller.last7DaysRates[i];
                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: item.rate,
                                  width: 16,
                                  color: primary,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                  backDrawRodData: BackgroundBarChartRodData(
                                    show: true,
                                    toY: 100,
                                    color: AppColors.primarySoft(isDark),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Most Consistent Medicines
            if (controller.consistentMedicines.isNotEmpty) ...[
              Text(
                'most_consistent'.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...controller.consistentMedicines.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${item.rate.round()}% (${item.taken}/${item.total})',
                              style: TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (item.rate / 100).clamp(0.0, 1.0),
                            minHeight: 7,
                            color: AppColors.success,
                            backgroundColor: AppColors.successSoft(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}

class _AdherenceCard extends StatelessWidget {
  final String title;
  final double percent;
  final Color color;

  const _AdherenceCard({
    required this.title,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Text(
            '${percent.round()}%',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _CountMetric extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _CountMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
