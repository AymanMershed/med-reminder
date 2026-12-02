import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/constants/app_colors.dart';
import '../../data/models/dose_log_model.dart';
import '../../utils/date_time_utils.dart';
import '../common/app_card.dart';
import '../common/status_badge.dart';

/// Card displaying a single scheduled/logged dose with optional quick actions.
class DoseCard extends StatelessWidget {
  final DoseLogModel dose;
  final VoidCallback? onTap;
  final VoidCallback? onConfirmTaken;
  final VoidCallback? onSnooze;

  const DoseCard({
    super.key,
    required this.dose,
    this.onTap,
    this.onConfirmTaken,
    this.onSnooze,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = dose.isLate && dose.status == DoseStatus.scheduled
        ? AppColors.danger
        : dose.status.color;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              dose.medicineForm.icon,
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dose.medicineName,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      dose.formattedDosage,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '• ${DateTimeUtils.formatTime(dose.scheduledAt)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                if (dose.takenAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${'taken_at'.tr}: ${DateTimeUtils.formatTime(dose.takenAt!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.success,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(status: dose.status),
              if (dose.isPending && onConfirmTaken != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onSnooze != null)
                      InkWell(
                        onTap: onSnooze,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.warningSoft(isDark),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.snooze_rounded,
                            size: 18,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    if (onSnooze != null) const SizedBox(width: 6),
                    InkWell(
                      onTap: onConfirmTaken,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successSoft(isDark),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
