import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../services/attendance_engine.dart';
import '../theme/safebunk_theme.dart';

class SubjectAttendanceCard extends StatelessWidget {
  final SubjectAttendanceSummary summary;
  final VoidCallback onTap;
  final VoidCallback onMarkPresent;
  final VoidCallback onMarkAbsent;
  final bool superMode;
  final VoidCallback? onMarkProxy;

  const SubjectAttendanceCard({
    super.key,
    required this.summary,
    required this.onTap,
    required this.onMarkPresent,
    required this.onMarkAbsent,
    this.superMode = false,
    this.onMarkProxy,
  });

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final cs = context.colors;
    final subject = summary.subject;
    final stats = summary.overallStats;
    final statusColor = stats.conducted == 0
        ? sb.mutedTextColor
        : sb.colorForHealth(stats.healthStatus);

    final String targetMessage;
    if (stats.conducted == 0) {
      targetMessage = 'Target ${stats.targetPercentage.toStringAsFixed(0)}%';
    } else if (stats.isTargetImpossible) {
      targetMessage = '100% target unreachable';
    } else if (!stats.isEligible) {
      targetMessage =
          'Need ${stats.lecturesRequired} lecture${stats.lecturesRequired == 1 ? '' : 's'} for ${stats.targetPercentage.toStringAsFixed(0)}%';
    } else if (stats.maxSafeBunks == 0) {
      targetMessage = 'On target (${stats.targetPercentage.toStringAsFixed(0)}%)';
    } else {
      targetMessage =
          'Safe to bunk ${stats.maxSafeBunks} lecture${stats.maxSafeBunks == 1 ? '' : 's'}';
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: stats.conducted == 0
                          ? sb.mutedTextColor.withValues(alpha: 0.4)
                          : statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      subject.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    stats.conducted == 0
                        ? '—%'
                        : '${stats.percentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    superMode && stats.proxy > 0
                        ? '${stats.attended} / ${stats.conducted} (${stats.proxy} proxy)'
                        : '${stats.attended} / ${stats.conducted} lectures',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: sb.mutedTextColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      targetMessage,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: stats.healthStatus == AttendanceHealthStatus.below
                            ? statusColor
                            : sb.mutedTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: stats.conducted == 0
                      ? 0
                      : (stats.percentage / 100.0).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: cs.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onMarkPresent,
                      style: FilledButton.styleFrom(
                        backgroundColor: sb.safeBgColor,
                        foregroundColor: sb.safeColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Present'),
                      ),
                    ),
                  ),
                  if (superMode && onMarkProxy != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: onMarkProxy,
                        style: FilledButton.styleFrom(
                          backgroundColor: sb.proxyBgColor,
                          foregroundColor: sb.proxyColor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.how_to_reg_rounded, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Proxy'),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onMarkAbsent,
                      style: FilledButton.styleFrom(
                        backgroundColor: sb.belowBgColor,
                        foregroundColor: sb.belowColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 16),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Absent'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
