import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/faculty_crud_dialogs.dart';
import '../widgets/lecture_schedule_tile.dart';
import '../widgets/proxy_by_dialog.dart';
import '../widgets/status_pill.dart';
import '../widgets/subject_attendance_card.dart';
import 'attendance_calendar_screen.dart';
import 'daily_attendance_screen.dart';
import 'lecture_detail_screen.dart';
import 'settings_screen.dart';
import 'subject_detail_screen.dart';
import 'subjects_screen.dart';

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
    final todayKey = TimeUtils.formatDateKey(DateTime.now());
    final todayLectures = store.lecturesForDate(todayKey);
    final nowMins = TimeUtils.minutesFromDateTime(DateTime.now());
    final summaries = store.subjectSummaries;

    final attentionSubjects = summaries
        .where((s) =>
            s.overallStats.conducted > 0 &&
            (!s.overallStats.isEligible ||
                s.overallStats.healthStatus ==
                    AttendanceHealthStatus.approaching))
        .toList()
      ..sort((a, b) =>
          a.overallStats.percentage.compareTo(b.overallStats.percentage));

    final overallColor = overall.conducted == 0
        ? cs.primary
        : sb.colorForHealth(overall.healthStatus);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SafeBunk',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              TimeUtils.formatDisplayDate(todayKey),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: sb.mutedTextColor,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: store.superModeEnabled
                ? 'Lock Super Mode'
                : 'Unlock Super Mode',
            icon: Icon(
              store.superModeEnabled
                  ? Icons.lock_open_rounded
                  : Icons.lock_outline_rounded,
              color: store.superModeEnabled ? sb.proxyColor : null,
            ),
            onPressed: () async {
              final result = await store.toggleSuperMode();
              if (!context.mounted) return;
              if (!result.authenticated && result.message != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(result.message!)),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Attendance Calendar',
            icon: const Icon(Icons.calendar_month_outlined),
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
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Overall Attendance Summary & Target Progress
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store.activeSemester?.name ?? 'Overall Attendance',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: sb.mutedTextColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                overall.conducted == 0
                                    ? '—%'
                                    : '${overall.percentage.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: overallColor,
                                  letterSpacing: -0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: overall.conducted == 0
                              ? 'No classes yet'
                              : overall.isEligible
                                  ? 'On Track'
                                  : 'Below Target',
                          color: overall.conducted == 0
                              ? sb.neutralColor
                              : overallColor,
                          backgroundColor: overall.conducted == 0
                              ? sb.neutralBgColor
                              : sb.bgForHealth(overall.healthStatus),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: overall.conducted == 0
                            ? 0
                            : (overall.percentage / 100.0).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: cs.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(overallColor),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            store.superModeEnabled
                                ? '${overall.attended} / ${overall.conducted} attended (${overall.proxy} proxy) • Target ${overall.targetPercentage.toStringAsFixed(0)}%'
                                : '${overall.attended} / ${overall.conducted} attended • Target ${overall.targetPercentage.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: sb.mutedTextColor,
                            ),
                          ),
                        ),
                        if (store.superModeEnabled)
                          StatusBadge(
                            label: 'Super Mode',
                            color: sb.proxyColor,
                            backgroundColor: sb.proxyBgColor,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      overall.summaryMessage,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: overall.conducted == 0
                            ? sb.mutedTextColor
                            : overallColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DailyAttendanceScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.fact_check_outlined, size: 19),
                        label: const Text('MARK ATTENDANCE'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Today's Upcoming & Scheduled Lectures
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today’s Classes',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (store.activeTimetable != null)
                        Text(
                          store.activeTimetable!.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: sb.mutedTextColor,
                          ),
                        ),
                    ],
                  ),
                ),
                if (todayLectures.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _bulkMode = !_bulkMode;
                        _selectedLectureIds.clear();
                      });
                    },
                    child: Text(_bulkMode ? 'Done' : 'Bulk Mark'),
                  ),
              ],
            ),

            if (_bulkMode && todayLectures.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (_selectedLectureIds.length == todayLectures.length) {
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
                    child: const Text('Present'),
                  ),
                  if (store.superModeEnabled)
                    FilledButton.tonal(
                      onPressed: _selectedLectureIds.isEmpty
                          ? null
                          : () async {
                              final proxyBy = await ProxyByDialog.show(
                                context,
                                store,
                                title: 'Who did these proxies?',
                              );
                              if (proxyBy == null) return;
                              await store.markBulkAttendance(
                                _selectedLectureIds.toList(),
                                AttendanceStatus.proxy,
                                proxyBy: proxyBy,
                              );
                              setState(() {
                                _bulkMode = false;
                                _selectedLectureIds.clear();
                              });
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: sb.proxyBgColor,
                        foregroundColor: sb.proxyColor,
                      ),
                      child: const Text('Proxy'),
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
                    child: const Text('Absent'),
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
                    child: const Text('Cancelled'),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 10),

            if (todayLectures.isEmpty)
              EmptyStateView(
                icon: Icons.event_available_rounded,
                title: store.subjects.isEmpty
                    ? 'Welcome to SafeBunk'
                    : 'No classes scheduled today',
                subtitle: store.subjects.isEmpty
                    ? 'Add your subjects and timetable, or load a sample semester to explore.'
                    : 'Enjoy your day off or log an extra lecture manually.',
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
                    superMode: store.superModeEnabled,
                    onToggleSelect: () {
                      setState(() {
                        if (!_selectedLectureIds.add(lec.id)) {
                          _selectedLectureIds.remove(lec.id);
                        }
                      });
                    },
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
                        lec.id,
                        status,
                        proxyBy: proxyBy,
                      );
                    },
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

            if (summaries.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Needs Attention',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () => store.setNavIndex(1),
                    child: const Text('All Subjects'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (attentionSubjects.isEmpty)
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.check_circle_outline_rounded,
                      color: sb.safeColor,
                    ),
                    title: const Text(
                      'All subjects are on track',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Every subject meets or has no missed classes below your target.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: sb.mutedTextColor,
                      ),
                    ),
                    onTap: () => store.setNavIndex(1),
                  ),
                )
              else
                ...attentionSubjects.map(
                  (summary) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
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
                      superMode: store.superModeEnabled,
                      onMarkProxy: store.superModeEnabled
                          ? () => QuickMarkSubjectHelper.markWithFacultyPicker(
                                context,
                                store,
                                summary.subject,
                                AttendanceStatus.proxy,
                              )
                          : null,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
