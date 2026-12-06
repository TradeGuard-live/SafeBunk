import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../services/attendance_engine.dart';
import '../theme/safebunk_theme.dart';

class SubjectAttendanceCard extends StatelessWidget {
  final SubjectAttendanceSummary summary;
  final VoidCallback onTap;
  final VoidCallback onMarkPresent;
  final VoidCallback onMarkAbsent;
  final VoidCallback onMarkCancelled;
  final VoidCallback onEdit;
  final VoidCallback? onMapFaculty;
  final VoidCallback onSimulate;
  final VoidCallback onArchiveOrDelete;

  const SubjectAttendanceCard({
    super.key,
    required this.summary,
    required this.onTap,
    required this.onMarkPresent,
    required this.onMarkAbsent,
    required this.onMarkCancelled,
    required this.onEdit,
    this.onMapFaculty,
    required this.onSimulate,
    required this.onArchiveOrDelete,
  });

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final cs = context.colors;
    final subject = summary.subject;
    final stats = summary.overallStats;
    final subjectColor = Color(subject.colorValue);
    final statusColor = sb.colorForHealth(stats.healthStatus);
    final statusBg = sb.bgForHealth(stats.healthStatus);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 4.5, color: subjectColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: subjectColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Center(
                          child: Text(
                            subject.shortName.isNotEmpty
                                ? subject.shortName.toUpperCase()
                                : subject.name
                                    .substring(
                                        0, subject.name.length >= 2 ? 2 : 1)
                                    .toUpperCase(),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: subjectColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              subject.name,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${stats.attended} / ${stats.conducted} lectures • Target ${stats.targetPercentage.toStringAsFixed(0)}%'
                              '${stats.cancelled > 0 ? ' • ${stats.cancelled} cancelled' : ''}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: sb.mutedTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          stats.conducted == 0
                              ? '—%'
                              : '${stats.percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          color: sb.mutedTextColor,
                        ),
                        onSelected: (value) {
                          switch (value) {
                            case 'details':
                              onTap();
                            case 'map_faculty':
                              onMapFaculty?.call();
                            case 'simulate':
                              onSimulate();
                            case 'cancelled':
                              onMarkCancelled();
                            case 'edit':
                              onEdit();
                            case 'delete':
                              onArchiveOrDelete();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'details',
                            child: ListTile(
                              dense: true,
                              leading: Icon(Icons.groups_rounded),
                              title: Text('Faculties & History'),
                            ),
                          ),
                          if (onMapFaculty != null)
                            const PopupMenuItem(
                              value: 'map_faculty',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.person_add_alt_1_rounded),
                                title: Text('Map Faculty / Lab'),
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'simulate',
                            child: ListTile(
                              dense: true,
                              leading: Icon(Icons.calculate_rounded),
                              title: Text('What-If Simulator'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'cancelled',
                            child: ListTile(
                              dense: true,
                              leading: Icon(Icons.block_rounded),
                              title: Text('Log Cancelled Class'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              dense: true,
                              leading: Icon(Icons.edit_rounded),
                              title: Text('Edit Subject'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              dense: true,
                              leading: Icon(Icons.archive_outlined),
                              title: Text('Archive / Delete'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: stats.conducted == 0
                          ? 0
                          : (stats.percentage / 100.0).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: cs.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          stats.healthStatus == AttendanceHealthStatus.below
                              ? Icons.warning_amber_rounded
                              : stats.healthStatus ==
                                      AttendanceHealthStatus.safe
                                  ? Icons.verified_rounded
                                  : Icons.info_outline_rounded,
                          size: 16,
                          color: statusColor,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            stats.summaryMessage,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (summary.theoryBreakdowns.isNotEmpty ||
                      summary.labBreakdowns.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...summary.theoryBreakdowns.map(
                          (tb) => _MiniFacultyPill(
                            label:
                                '${tb.faculty?.shortCode.isNotEmpty == true ? tb.faculty!.shortCode : tb.displayName}: ${tb.stats.conducted == 0 ? '—' : '${tb.stats.percentage.toStringAsFixed(0)}%'}',
                            color: sb.colorForHealth(tb.stats.healthStatus),
                          ),
                        ),
                        ...summary.labBreakdowns.map(
                          (lb) => _MiniFacultyPill(
                            label:
                                '${lb.faculty?.shortCode.isNotEmpty == true ? 'Lab ${lb.faculty!.shortCode}' : (lb.subjectFaculty.labName.isNotEmpty ? lb.subjectFaculty.labName : 'Lab ${lb.displayName}')}: ${lb.stats.conducted == 0 ? '—' : '${lb.stats.percentage.toStringAsFixed(0)}%'}',
                            color: sb.colorForHealth(lb.stats.healthStatus),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: onMarkPresent,
                          style: FilledButton.styleFrom(
                            backgroundColor: sb.safeBgColor,
                            foregroundColor: sb.safeColor,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text(
                            'Present',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: onMarkAbsent,
                          style: FilledButton.styleFrom(
                            backgroundColor: sb.belowBgColor,
                            foregroundColor: sb.belowColor,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text(
                            'Absent',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniFacultyPill extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniFacultyPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
