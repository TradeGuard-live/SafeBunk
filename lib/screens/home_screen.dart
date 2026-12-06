import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/faculty_crud_dialogs.dart';
import '../widgets/lecture_schedule_tile.dart';
import '../widgets/status_pill.dart';
import '../widgets/subject_attendance_card.dart';
import '../widgets/what_if_simulator_sheet.dart';
import 'attendance_calendar_screen.dart';
import 'daily_attendance_screen.dart';
import 'lecture_detail_screen.dart';
import 'settings_screen.dart';
import 'subject_detail_screen.dart';
import 'subjects_screen.dart';
import 'theme_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _bulkMode = false;
  final Set<String> _selectedLectureIds = {};

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    final overall = store.overallStats;
    final streaks = store.streaks;
    final todayKey = TimeUtils.formatDateKey(DateTime.now());
    final todayLectures = store.lecturesForDate(todayKey);
    final nowMins = TimeUtils.minutesFromDateTime(DateTime.now());
    final summaries = store.subjectSummaries;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [sb.heroGradientStart, sb.heroGradientEnd],
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SafeBunk',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                ),
                Text(
                  store.activeSemester?.name ?? 'Semester',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: sb.mutedTextColor,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Attendance Calendar',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AttendanceCalendarScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Themes & Aesthetics',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ThemeSettingsScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await store.ensureDailyScheduleGenerated(todayKey);
          await store.refresh();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            // Hero Attendance Overview Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [sb.heroGradientStart, sb.heroGradientEnd],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: sb.heroGradientStart.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      AttendanceRingGauge(
                        percentage: overall.percentage,
                        size: 94,
                        strokeWidth: 9,
                        subtitle:
                            'Target ${overall.targetPercentage.toStringAsFixed(0)}%',
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                overall.conducted == 0
                                    ? 'READY TO START'
                                    : overall.isEligible
                                        ? 'ELIGIBLE • ON TRACK'
                                        : 'ATTENTION NEEDED',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${overall.attended} / ${overall.conducted} Lectures',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              overall.summaryMessage,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 12.8,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _HeroStat(
                          label: 'Attended',
                          value: '${overall.attended}',
                        ),
                        _HeroStat(
                          label: 'Missed',
                          value: '${overall.missed}',
                        ),
                        _HeroStat(
                          label: 'Cancelled',
                          value: '${overall.cancelled}',
                        ),
                        _HeroStat(
                          label: 'Streak',
                          value: '${streaks.currentStreak}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Prominent MARK ATTENDANCE CTA + Quick Actions
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DailyAttendanceScreen(),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.fact_check_rounded),
                    label: const Text(
                      'MARK ATTENDANCE',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      WhatIfSimulatorSheet.show(
                        context,
                        title: 'Overall Semester Projection',
                        baseline: overall,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.calculate_outlined, size: 19),
                    label: const Text(
                      'What-If',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Today's Schedule Section
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today’s Schedule',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${TimeUtils.formatDisplayDate(todayKey)}'
                        '${store.activeTimetable != null ? ' • ${store.activeTimetable!.name}' : ''}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: sb.mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (todayLectures.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _bulkMode = !_bulkMode;
                        _selectedLectureIds.clear();
                      });
                    },
                    icon: Icon(
                      _bulkMode ? Icons.close_rounded : Icons.checklist_rounded,
                      size: 18,
                    ),
                    label: Text(_bulkMode ? 'Cancel' : 'Bulk'),
                  ),
              ],
            ),

            if (_bulkMode && todayLectures.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: sb.accentSoftColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          if (_selectedLectureIds.length ==
                              todayLectures.length) {
                            _selectedLectureIds.clear();
                          } else {
                            _selectedLectureIds.addAll(
                              todayLectures.map((e) => e.lecture.id),
                            );
                          }
                        });
                      },
                      child: Text(
                        _selectedLectureIds.length == todayLectures.length
                            ? 'Deselect All'
                            : 'Select All',
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: _selectedLectureIds.isEmpty
                          ? null
                          : () async {
                              await store.markBulkAttendance(
                                _selectedLectureIds.toList(),
                                AttendanceStatus.present,
                              );
                              setState(() {
                                _bulkMode = false;
                                _selectedLectureIds.clear();
                              });
                            },
                      child: const Text('All Present'),
                    ),
                    FilledButton.tonal(
                      onPressed: _selectedLectureIds.isEmpty
                          ? null
                          : () async {
                              await store.markBulkAttendance(
                                _selectedLectureIds.toList(),
                                AttendanceStatus.absent,
                              );
                              setState(() {
                                _bulkMode = false;
                                _selectedLectureIds.clear();
                              });
                            },
                      child: const Text('All Absent'),
                    ),
                    FilledButton.tonal(
                      onPressed: _selectedLectureIds.isEmpty
                          ? null
                          : () async {
                              await store.markBulkAttendance(
                                _selectedLectureIds.toList(),
                                AttendanceStatus.cancelled,
                              );
                              setState(() {
                                _bulkMode = false;
                                _selectedLectureIds.clear();
                              });
                            },
                      child: const Text('All Cancelled'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),

            if (todayLectures.isEmpty)
              EmptyStateView(
                icon: Icons.event_available_rounded,
                title: store.subjects.isEmpty
                    ? 'Welcome to SafeBunk'
                    : 'No lectures scheduled today',
                subtitle: store.subjects.isEmpty
                    ? 'Add your subjects and create a timetable, or load a sample semester to explore all features immediately.'
                    : 'Either today is a holiday in your active timetable, or you can log an extra lecture manually.',
                actionLabel: store.subjects.isEmpty
                    ? 'Add First Subject'
                    : 'Log Extra Class',
                onAction: () {
                  if (store.subjects.isEmpty) {
                    SubjectFormDialog.show(context);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DailyAttendanceScreen(),
                      ),
                    );
                  }
                },
                secondaryLabel:
                    store.subjects.isEmpty ? 'Load Sample Semester' : null,
                onSecondary: store.subjects.isEmpty
                    ? () => store.seedDemoSemesterData()
                    : null,
              )
            else
              ...todayLectures.map((item) {
                final lec = item.lecture;
                final isLive = nowMins >= lec.startTimeMinutes &&
                    nowMins < lec.endTimeMinutes;
                final isUpcoming = !isLive &&
                    lec.startTimeMinutes > nowMins &&
                    lec.startTimeMinutes - nowMins <= 45;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LectureScheduleTile(
                    item: item,
                    isLiveNow: isLive,
                    isUpcoming: isUpcoming,
                    selectionMode: _bulkMode,
                    isSelected: _selectedLectureIds.contains(lec.id),
                    onToggleSelect: () {
                      setState(() {
                        if (!_selectedLectureIds.add(lec.id)) {
                          _selectedLectureIds.remove(lec.id);
                        }
                      });
                    },
                    onStatusSelected: (status) =>
                        store.markLectureAttendance(lec.id, status),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LectureDetailScreen(lectureId: lec.id),
                        ),
                      );
                    },
                  ),
                );
              }),

            const SizedBox(height: 18),

            // Subjects Quick Dashboard
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subjects Overview',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: () => store.setNavIndex(1),
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (summaries.isEmpty)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: sb.accentSoftColor,
                    child: Icon(Icons.menu_book_rounded, color: cs.primary),
                  ),
                  title: const Text('No subjects added yet'),
                  subtitle: const Text(
                    'Tap to add subjects, faculties, and labs',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => SubjectFormDialog.show(context),
                ),
              )
            else
              ...summaries.map(
                (summary) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SubjectAttendanceCard(
                    summary: summary,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SubjectDetailScreen(
                            subjectId: summary.subject.id,
                          ),
                        ),
                      );
                    },
                    onMarkPresent: () =>
                        QuickMarkSubjectHelper.markWithFacultyPicker(
                      context,
                      store,
                      summary.subject,
                      AttendanceStatus.present,
                    ),
                    onMarkAbsent: () =>
                        QuickMarkSubjectHelper.markWithFacultyPicker(
                      context,
                      store,
                      summary.subject,
                      AttendanceStatus.absent,
                    ),
                    onMarkCancelled: () =>
                        QuickMarkSubjectHelper.markWithFacultyPicker(
                      context,
                      store,
                      summary.subject,
                      AttendanceStatus.cancelled,
                    ),
                    onEdit: () => SubjectFormDialog.show(
                      context,
                      existing: summary.subject,
                    ),
                    onMapFaculty: () => MapFacultySubjectDialog.show(
                      context,
                      initialSubject: summary.subject,
                    ),
                    onSimulate: () => WhatIfSimulatorSheet.show(
                      context,
                      title: summary.subject.name,
                      baseline: summary.overallStats,
                    ),
                    onArchiveOrDelete: () async {
                      final hardDeleted = await store.deleteOrArchiveSubject(
                        summary.subject.id,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              hardDeleted
                                  ? '${summary.subject.name} deleted.'
                                  : '${summary.subject.name} archived to preserve attendance & notes history.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
