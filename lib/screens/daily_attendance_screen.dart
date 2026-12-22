import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/lecture_schedule_tile.dart';
import '../widgets/proxy_by_dialog.dart';
import '../widgets/status_pill.dart';
import 'attendance_calendar_screen.dart';
import 'lecture_detail_screen.dart';

class DailyAttendanceScreen extends StatefulWidget {
  final String? initialDateKey;

  const DailyAttendanceScreen({super.key, this.initialDateKey});

  @override
  State<DailyAttendanceScreen> createState() => _DailyAttendanceScreenState();
}

class _DailyAttendanceScreenState extends State<DailyAttendanceScreen> {
  late String _dateKey;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _dateKey = widget.initialDateKey ?? TimeUtils.formatDateKey(DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SafeBunkStore>().ensureDailyScheduleGenerated(_dateKey);
    });
  }

  Future<void> _changeDate(DateTime date) async {
    final key = TimeUtils.formatDateKey(date);
    setState(() {
      _dateKey = key;
      _selectedIds.clear();
    });
    await context.read<SafeBunkStore>().ensureDailyScheduleGenerated(key);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;
    final currentDt = TimeUtils.parseDateKey(_dateKey);
    final lectures = store.lecturesForDate(_dateKey);
    final todayKey = TimeUtils.formatDateKey(DateTime.now());
    final nowMins = TimeUtils.minutesFromDateTime(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Attendance'),
        actions: [
          IconButton(
            tooltip: 'Calendar View',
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
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_daily_attendance',
        onPressed: () => _showAddExtraLectureDialog(context, store),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Extra Class'),
      ),
      body: Column(
        children: [
          // Historical / Daily Date Navigator
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: sb.cardBorderColor),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () =>
                      _changeDate(currentDt.subtract(const Duration(days: 1))),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: currentDt,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        await _changeDate(picked);
                      }
                    },
                    child: Column(
                      children: [
                        Text(
                          _dateKey == todayKey
                              ? 'Today • ${TimeUtils.formatDisplayDate(_dateKey)}'
                              : TimeUtils.formatDisplayDate(_dateKey),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          'Tap to pick any historical date',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: sb.mutedTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      _changeDate(currentDt.add(const Duration(days: 1))),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),

          if (lectures.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: sb.accentSoftColor.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Bulk Actions (${_selectedIds.isEmpty ? 'All ${lectures.length}' : '${_selectedIds.length} selected'})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (_selectedIds.length == lectures.length) {
                                _selectedIds.clear();
                              } else {
                                _selectedIds.addAll(
                                  lectures.map((e) => e.lecture.id),
                                );
                              }
                            });
                          },
                          child: Text(
                            _selectedIds.length == lectures.length
                                ? 'Clear'
                                : 'Select All',
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilledButton.tonal(
                          onPressed: () {
                            final ids = _selectedIds.isEmpty
                                ? lectures.map((e) => e.lecture.id).toList()
                                : _selectedIds.toList();
                            store.markBulkAttendance(
                                ids, AttendanceStatus.present);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: sb.safeBgColor,
                            foregroundColor: sb.safeColor,
                          ),
                          child: const Text('Mark Present'),
                        ),
                        if (store.superModeEnabled)
                          FilledButton.tonal(
                            onPressed: () async {
                              final ids = _selectedIds.isEmpty
                                  ? lectures.map((e) => e.lecture.id).toList()
                                  : _selectedIds.toList();
                              final proxyBy = await ProxyByDialog.show(
                                context,
                                store,
                                title: 'Who did these proxies?',
                              );
                              if (proxyBy == null) return;
                              await store.markBulkAttendance(
                                ids,
                                AttendanceStatus.proxy,
                                proxyBy: proxyBy,
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: sb.proxyBgColor,
                              foregroundColor: sb.proxyColor,
                            ),
                            child: const Text('Mark Proxy'),
                          ),
                        FilledButton.tonal(
                          onPressed: () {
                            final ids = _selectedIds.isEmpty
                                ? lectures.map((e) => e.lecture.id).toList()
                                : _selectedIds.toList();
                            store.markBulkAttendance(
                                ids, AttendanceStatus.absent);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: sb.belowBgColor,
                            foregroundColor: sb.belowColor,
                          ),
                          child: const Text('Mark Absent'),
                        ),
                        FilledButton.tonal(
                          onPressed: () {
                            final ids = _selectedIds.isEmpty
                                ? lectures.map((e) => e.lecture.id).toList()
                                : _selectedIds.toList();
                            store.markBulkAttendance(
                                ids, AttendanceStatus.cancelled);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: sb.neutralBgColor,
                            foregroundColor: sb.neutralColor,
                          ),
                          child: const Text('Mark Cancelled'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 10),

          Expanded(
            child: lectures.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyStateView(
                      icon: Icons.event_busy_rounded,
                      title: 'No lectures on ${TimeUtils.formatShortDate(_dateKey)}',
                      subtitle:
                          'No classes in the active timetable for this weekday. You can add an extra or rescheduled lecture manually.',
                      actionLabel: 'Add Extra Class',
                      onAction: () => _showAddExtraLectureDialog(context, store),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: lectures.length,
                    itemBuilder: (context, index) {
                      final item = lectures[index];
                      final lec = item.lecture;
                      final isToday = _dateKey == todayKey;
                      final isLive = isToday &&
                          nowMins >= lec.startTimeMinutes &&
                          nowMins < lec.endTimeMinutes;
                      final isUpcoming = isToday &&
                          !isLive &&
                          lec.startTimeMinutes > nowMins &&
                          lec.startTimeMinutes - nowMins <= 45;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: LectureScheduleTile(
                          item: item,
                          isLiveNow: isLive,
                          isUpcoming: isUpcoming,
                          selectionMode: true,
                          isSelected: _selectedIds.contains(lec.id),
                          superMode: store.superModeEnabled,
                          onToggleSelect: () {
                            setState(() {
                              if (!_selectedIds.add(lec.id)) {
                                _selectedIds.remove(lec.id);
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
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddExtraLectureDialog(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    if (store.subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a subject first.')),
      );
      return;
    }

    Subject selectedSubject = store.subjects.first;
    String? selectedSfId;
    LectureType selectedType = LectureType.theory;
    AttendanceStatus selectedStatus = AttendanceStatus.present;
    TimeOfDay start = const TimeOfDay(hour: 14, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 15, minute: 0);
    final roomCtrl = TextEditingController();
    final topicCtrl = TextEditingController();
    final proxyByCtrl = TextEditingController();
    bool isRescheduled = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final sfOptions = store.subjectFaculties
              .where((sf) => sf.subjectId == selectedSubject.id)
              .toList();
          if (selectedSfId != null &&
              !sfOptions.any((e) => e.id == selectedSfId)) {
            selectedSfId = null;
          }

          return AlertDialog(
            title: const Text('Add Extra / Rescheduled Lecture'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Subject>(
                    initialValue: selectedSubject,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: store.subjects
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.name),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDlg(() {
                          selectedSubject = val;
                          selectedSfId = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  if (sfOptions.isNotEmpty)
                    DropdownButtonFormField<String?>(
                      initialValue: selectedSfId,
                      decoration:
                          const InputDecoration(labelText: 'Faculty / Lab'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        ...sfOptions.map((sf) {
                          final fac = store.facultyMap[sf.facultyId];
                          final roleLabel = sf.role == LectureType.lab &&
                                  sf.labName.trim().isNotEmpty
                              ? sf.labName
                              : sf.role.label;
                          return DropdownMenuItem<String?>(
                            value: sf.id,
                            child: Text(
                              '${fac?.name ?? 'Faculty'} ($roleLabel)',
                            ),
                          );
                        }),
                      ],
                      onChanged: (val) => setDlg(() {
                        selectedSfId = val;
                        if (val != null) {
                          final picked = store.subjectFacultyMap[val];
                          if (picked != null) {
                            selectedType = picked.role;
                            if (roomCtrl.text.isEmpty &&
                                picked.roomNumber.isNotEmpty) {
                              roomCtrl.text = picked.roomNumber;
                            }
                          }
                        }
                      }),
                    ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<LectureType>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: LectureType.values
                        .map((t) =>
                            DropdownMenuItem(value: t, child: Text(t.label)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDlg(() => selectedType = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: start,
                            );
                            if (picked != null) setDlg(() => start = picked);
                          },
                          child: Text('Start: ${start.format(ctx)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: end,
                            );
                            if (picked != null) setDlg(() => end = picked);
                          },
                          child: Text('End: ${end.format(ctx)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<AttendanceStatus>(
                    initialValue: selectedStatus,
                    decoration:
                        const InputDecoration(labelText: 'Initial Status'),
                    items: AttendanceStatus.visibleStatuses(
                      superMode: store.superModeEnabled,
                    )
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s.label)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDlg(() => selectedStatus = val);
                    },
                  ),
                  if (store.superModeEnabled &&
                      selectedStatus == AttendanceStatus.proxy) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: proxyByCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Proxy done by (Optional)',
                        hintText: 'e.g., Rahul',
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: roomCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Room / Lab Number'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: topicCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Topic (Optional)'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mark as Rescheduled'),
                    value: isRescheduled,
                    onChanged: (v) => setDlg(() => isRescheduled = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final sMin = start.hour * 60 + start.minute;
                  final eMin = end.hour * 60 + end.minute;
                  if (eMin <= sMin) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('End time must be after start time.'),
                      ),
                    );
                    return;
                  }
                  await store.addExtraOrManualLecture(
                    subjectId: selectedSubject.id,
                    subjectFacultyId: selectedSfId,
                    dateKey: _dateKey,
                    startTimeMinutes: sMin,
                    endTimeMinutes: eMin,
                    type: selectedType,
                    roomNumber: roomCtrl.text.trim(),
                    topic: topicCtrl.text.trim(),
                    initialStatus: selectedStatus,
                    proxyBy: selectedStatus == AttendanceStatus.proxy
                        ? proxyByCtrl.text.trim()
                        : '',
                    isRescheduled: isRescheduled,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Lecture'),
              ),
            ],
          );
        },
      ),
    );
  }
}
