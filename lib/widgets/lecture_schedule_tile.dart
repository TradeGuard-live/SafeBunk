import 'package:flutter/material.dart';

import '../data/safebunk_repository.dart';
import '../models/enums.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import 'status_pill.dart';

class LectureScheduleTile extends StatelessWidget {
  final LectureWithDetails item;
  final bool isLiveNow;
  final bool isUpcoming;
  final bool isSelected;
  final bool selectionMode;
  final ValueChanged<AttendanceStatus> onStatusSelected;
  final VoidCallback onTap;
  final VoidCallback? onToggleSelect;

  const LectureScheduleTile({
    super.key,
    required this.item,
    this.isLiveNow = false,
    this.isUpcoming = false,
    this.isSelected = false,
    this.selectionMode = false,
    required this.onStatusSelected,
    required this.onTap,
    this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final cs = context.colors;
    final lec = item.lecture;
    final subjColor = Color(item.subject?.colorValue ?? cs.primary.toARGB32());

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isLiveNow
              ? cs.primary
              : isSelected
                  ? cs.primary
                  : sb.cardBorderColor,
          width: isLiveNow || isSelected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: selectionMode ? onToggleSelect : onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (selectionMode) ...[
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) => onToggleSelect?.call(),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Container(
                    width: 5,
                    height: 38,
                    decoration: BoxDecoration(
                      color: subjColor,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.displaySubjectName,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (isLiveNow)
                              _LivePill(label: 'LIVE NOW', color: cs.primary)
                            else if (isUpcoming)
                              _LivePill(
                                label: 'UPCOMING',
                                color: sb.neutralColor,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${TimeUtils.formatTimeRange(lec.startTimeMinutes, lec.endTimeMinutes)}'
                          ' • ${lec.type.label}'
                          '${lec.roomNumber.isNotEmpty ? ' • ${lec.roomNumber}' : ''}',
                          style: TextStyle(
                            fontSize: 12.2,
                            color: sb.mutedTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              size: 13.5,
                              color: sb.mutedTextColor,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${item.displayFacultyName} • Lecture #${lec.lectureNumber}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sb.mutedTextColor,
                                ),
                              ),
                            ),
                            if (item.noteCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: sb.accentSoftColor,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.description_outlined,
                                      size: 12,
                                      color: cs.primary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${item.noteCount}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  StatusBadge.fromAttendanceStatus(context, item.status),
                  const Spacer(),
                  _QuickStatusBtn(
                    label: 'P',
                    tooltip: 'Present',
                    active: item.status == AttendanceStatus.present,
                    activeColor: sb.safeColor,
                    activeBg: sb.safeBgColor,
                    onTap: () => onStatusSelected(AttendanceStatus.present),
                  ),
                  const SizedBox(width: 6),
                  _QuickStatusBtn(
                    label: 'A',
                    tooltip: 'Absent',
                    active: item.status == AttendanceStatus.absent,
                    activeColor: sb.belowColor,
                    activeBg: sb.belowBgColor,
                    onTap: () => onStatusSelected(AttendanceStatus.absent),
                  ),
                  const SizedBox(width: 6),
                  _QuickStatusBtn(
                    label: 'C',
                    tooltip: 'Cancelled',
                    active: item.status == AttendanceStatus.cancelled,
                    activeColor: sb.neutralColor,
                    activeBg: sb.neutralBgColor,
                    onTap: () => onStatusSelected(AttendanceStatus.cancelled),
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

class _LivePill extends StatelessWidget {
  final String label;
  final Color color;

  const _LivePill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _QuickStatusBtn extends StatelessWidget {
  final String label;
  final String tooltip;
  final bool active;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  const _QuickStatusBtn({
    required this.label,
    required this.tooltip,
    required this.active,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 36,
          height: 32,
          decoration: BoxDecoration(
            color: active ? activeBg : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? activeColor : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: active ? activeColor : cs.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
