import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/lecture_schedule_tile.dart';
import '../widgets/proxy_by_dialog.dart';
import 'daily_attendance_screen.dart';
import 'lecture_detail_screen.dart';

class AttendanceCalendarScreen extends StatefulWidget {
  const AttendanceCalendarScreen({super.key});

  @override
  State<AttendanceCalendarScreen> createState() =>
      _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState extends State<AttendanceCalendarScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _selectedDateKey = TimeUtils.formatDateKey(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;
    final heatmap = store.calendarHeatmap;
    final dayLectures = store.lecturesForDate(_selectedDateKey);

    final firstDayOfMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstDayOfMonth.weekday - 1; // Mon = 0 .. Sun = 6

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Calendar'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      DailyAttendanceScreen(initialDateKey: _selectedDateKey),
                ),
              );
            },
            icon: const Icon(Icons.edit_calendar_rounded, size: 18),
            label: const Text('Edit Day'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month - 1,
                            );
                          });
                        },
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        DateFormat('MMMM yyyy').format(_focusedMonth),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month + 1,
                            );
                          });
                        },
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: TimeUtils.weekdayShort
                        .map(
                          (d) => Expanded(
                            child: Center(
                              child: Text(
                                d,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: sb.mutedTextColor,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leadingBlanks + daysInMonth,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                    ),
                    itemBuilder: (context, index) {
                      if (index < leadingBlanks) {
                        return const SizedBox.shrink();
                      }
                      final dayNum = index - leadingBlanks + 1;
                      final dt = DateTime(
                          _focusedMonth.year, _focusedMonth.month, dayNum);
                      final key = TimeUtils.formatDateKey(dt);
                      final summary = heatmap[key];
                      final isSelected = key == _selectedDateKey;

                      Color bg = cs.surfaceContainerHighest.withValues(alpha: 0.4);
                      Color textCol = cs.onSurface;
                      if (summary != null) {
                        if (summary.conducted > 0) {
                          if (store.superModeEnabled &&
                              summary.proxy > 0 &&
                              summary.absent == 0) {
                            bg = sb.proxyBgColor;
                            textCol = sb.proxyColor;
                          } else if (summary.absent == 0) {
                            bg = sb.safeBgColor;
                            textCol = sb.safeColor;
                          } else if (summary.present == 0) {
                            bg = sb.belowBgColor;
                            textCol = sb.belowColor;
                          } else {
                            bg = sb.approachingBgColor;
                            textCol = sb.approachingColor;
                          }
                        } else if (summary.cancelled > 0) {
                          bg = sb.neutralBgColor;
                          textCol = sb.neutralColor;
                        }
                      }

                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          setState(() => _selectedDateKey = key);
                          await store.ensureDailyScheduleGenerated(key);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? cs.primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '$dayNum',
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: textCol,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(color: sb.safeColor, label: 'All Present'),
                      if (store.superModeEnabled)
                        _LegendDot(color: sb.proxyColor, label: 'Proxy'),
                      _LegendDot(
                          color: sb.approachingColor, label: 'Mixed Day'),
                      _LegendDot(color: sb.belowColor, label: 'All Absent'),
                      _LegendDot(color: sb.neutralColor, label: 'Cancelled'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Lectures on ${TimeUtils.formatDisplayDate(_selectedDateKey)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (dayLectures.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'No lectures recorded for this date.',
                      style: TextStyle(color: sb.mutedTextColor),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DailyAttendanceScreen(
                              initialDateKey: _selectedDateKey,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Manage Date Schedule'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...dayLectures.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LectureScheduleTile(
                  item: item,
                  superMode: store.superModeEnabled,
                  onStatusSelected: (status) async {
                    String proxyBy = '';
                    if (status == AttendanceStatus.proxy) {
                      final entered = await ProxyByDialog.show(
                        context,
                        store,
                        initialName: item.proxyBy,
                      );
                      if (entered == null) return;
                      proxyBy = entered;
                    }
                    await store.markLectureAttendance(
                      item.lecture.id,
                      status,
                      proxyBy: proxyBy,
                    );
                  },
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            LectureDetailScreen(lectureId: item.lecture.id),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
