import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/faculty_crud_dialogs.dart';
import '../widgets/status_pill.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  String? _viewingTimetableId;
  int _selectedDay = DateTime.now().weekday;
  bool _weeklyMode = false;
  List<TimetableEntry> _entries = [];
  bool _loadingEntries = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncActive());
  }

  Future<void> _syncActive() async {
    final store = context.read<SafeBunkStore>();
    final targetId = _viewingTimetableId ??
        store.activeTimetable?.id ??
        (store.timetables.isNotEmpty ? store.timetables.first.id : null);
    if (targetId != null) {
      await _loadEntries(targetId);
    }
  }

  Future<void> _loadEntries(String timetableId) async {
    setState(() {
      _viewingTimetableId = timetableId;
      _loadingEntries = true;
    });
    final list =
        await context.read<SafeBunkStore>().entriesForTimetable(timetableId);
    if (mounted) {
      setState(() {
        _entries = list;
        _loadingEntries = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;

    final timetables = store.timetables;
    Timetable? viewingTt;
    if (timetables.isNotEmpty) {
      viewingTt = timetables.cast<Timetable?>().firstWhere(
            (t) => t!.id == _viewingTimetableId,
            orElse: () => store.activeTimetable ?? timetables.first,
          );
      if (viewingTt != null && _viewingTimetableId != viewingTt.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && viewingTt != null) {
            _loadEntries(viewingTt.id);
          }
        });
      }
    }

    final dayEntries = _entries
        .where((e) => e.dayOfWeek == _selectedDay)
        .toList()
      ..sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));
    final todayWeekday = DateTime.now().weekday;
    final nowMins = TimeUtils.minutesFromDateTime(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Timetables'),
        actions: [
          IconButton(
            tooltip: _weeklyMode ? 'Daily View' : 'Weekly Overview',
            icon: Icon(
              _weeklyMode
                  ? Icons.view_day_rounded
                  : Icons.calendar_view_week_rounded,
            ),
            onPressed: () => setState(() => _weeklyMode = !_weeklyMode),
          ),
          IconButton(
            tooltip: 'Manage Timetable Versions',
            icon: const Icon(Icons.layers_outlined),
            onPressed: () => _showTimetableManagerSheet(context, store),
          ),
        ],
      ),
      floatingActionButton: viewingTt != null
          ? FloatingActionButton.extended(
              heroTag: 'fab_timetable_slot',
              onPressed: () => _showEntryEditorDialog(
                context,
                store,
                viewingTt!,
                _selectedDay,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Slot'),
            )
          : FloatingActionButton.extended(
              heroTag: 'fab_timetable_new',
              onPressed: () => _showCreateTimetableDialog(context, store),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Timetable'),
            ),
      body: timetables.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyStateView(
                icon: Icons.schedule_rounded,
                title: 'No timetables yet',
                subtitle:
                    'Create unlimited timetable versions, switch active schedules anytime, and preserve all past attendance.',
                actionLabel: 'Create Timetable',
                onAction: () => _showCreateTimetableDialog(context, store),
                secondaryLabel:
                    store.subjects.isEmpty ? 'Load Sample Semester' : null,
                onSecondary: store.subjects.isEmpty
                    ? () async {
                        await store.seedDemoSemesterData();
                        await _syncActive();
                      }
                    : null,
              ),
            )
          : Column(
              children: [
                // Active / Viewing Timetable Switcher Banner
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: viewingTt?.id,
                                isExpanded: true,
                                items: timetables.map((t) {
                                  return DropdownMenuItem(
                                    value: t.id,
                                    child: Row(
                                      children: [
                                        Icon(
                                          t.isActive
                                              ? Icons.check_circle_rounded
                                              : t.isArchived
                                                  ? Icons.archive_outlined
                                                  : Icons.radio_button_unchecked,
                                          size: 17,
                                          color: t.isActive
                                              ? sb.safeColor
                                              : sb.mutedTextColor,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${t.name} (v${t.version})${t.isArchived ? ' • Archived' : ''}',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (id) {
                                  if (id != null) _loadEntries(id);
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (viewingTt != null && !viewingTt.isActive)
                            FilledButton.tonal(
                              onPressed: () async {
                                final ttId = viewingTt!.id;
                                await store.activateTimetable(ttId);
                                await _loadEntries(ttId);
                              },
                              child: const Text('Activate'),
                            )
                          else if (viewingTt != null)
                            StatusBadge(
                              label: 'Active',
                              color: sb.safeColor,
                              backgroundColor: sb.safeBgColor,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                if (!_weeklyMode) ...[
                  // 7-Day Selector
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: 7,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final day = idx + 1;
                        final selected = day == _selectedDay;
                        final count = _entries
                            .where((e) => e.dayOfWeek == day)
                            .length;
                        return ChoiceChip(
                          label: Text(
                            '${TimeUtils.dayShort(day)}${count > 0 ? ' ($count)' : ''}',
                          ),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedDay = day),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                Expanded(
                  child: _loadingEntries
                      ? const Center(child: CircularProgressIndicator())
                      : _weeklyMode
                          ? _buildWeeklyView(context, store, viewingTt!)
                          : _buildDailyDraggableView(
                              context,
                              store,
                              viewingTt!,
                              dayEntries,
                              todayWeekday,
                              nowMins,
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildDailyDraggableView(
    BuildContext context,
    SafeBunkStore store,
    Timetable viewingTt,
    List<TimetableEntry> dayEntries,
    int todayWeekday,
    int nowMins,
  ) {
    final sb = context.sbTheme;
    final cs = context.colors;

    if (dayEntries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: EmptyStateView(
          icon: Icons.free_breakfast_rounded,
          title: 'Nothing scheduled on ${TimeUtils.dayName(_selectedDay)}',
          subtitle:
              'Tap "Add Slot" to schedule theory lectures, labs, or breaks/recess.',
          actionLabel: 'Add Slot',
          onAction: () => _showEntryEditorDialog(
            context,
            store,
            viewingTt,
            _selectedDay,
          ),
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: dayEntries.length,
      onReorderItem: (oldIdx, newIdx) async {
        final list = List<TimetableEntry>.from(dayEntries);
        final item = list.removeAt(oldIdx);
        list.insert(newIdx, item);
        await store.reorderDayEntries(viewingTt.id, _selectedDay, list);
        await _loadEntries(viewingTt.id);
      },
      itemBuilder: (context, index) {
        final entry = dayEntries[index];
        final isRecess = entry.entryType == TimetableEntryType.recess;
        final subject =
            entry.subjectId != null ? store.subjectMap[entry.subjectId] : null;
        final sf = entry.subjectFacultyId != null
            ? store.subjectFacultyMap[entry.subjectFacultyId]
            : null;
        final faculty = sf != null ? store.facultyMap[sf.facultyId] : null;
        final isToday = _selectedDay == todayWeekday && viewingTt.isActive;
        final isLive = isToday &&
            nowMins >= entry.startTimeMinutes &&
            nowMins < entry.endTimeMinutes;
        final isUpcoming = isToday &&
            !isLive &&
            entry.startTimeMinutes > nowMins &&
            entry.startTimeMinutes - nowMins <= 45;

        final title = isRecess
            ? (entry.titleOverride.isNotEmpty
                ? entry.titleOverride
                : 'Break / Recess')
            : (subject?.name ?? entry.titleOverride);
        final color = isRecess
            ? sb.neutralColor
            : Color(subject?.colorValue ?? cs.primary.toARGB32());

        return Card(
          key: ValueKey(entry.id),
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: isLive ? cs.primary : sb.cardBorderColor,
              width: isLive ? 1.8 : 1,
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
            onTap: () => _showEntryEditorDialog(
              context,
              store,
              viewingTt,
              _selectedDay,
              existing: entry,
            ),
            leading: Container(
              width: 8,
              height: 46,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (isLive)
                  StatusBadge(
                    label: 'NOW',
                    color: cs.primary,
                    backgroundColor: sb.accentSoftColor,
                  )
                else if (isUpcoming)
                  StatusBadge(
                    label: 'NEXT',
                    color: sb.neutralColor,
                    backgroundColor: sb.neutralBgColor,
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 3),
                Text(
                  '${TimeUtils.formatTimeRange(entry.startTimeMinutes, entry.endTimeMinutes)} • ${entry.entryType.label}'
                  '${entry.roomNumber.isNotEmpty ? ' • ${entry.roomNumber}' : ''}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: sb.mutedTextColor,
                    fontSize: 12.2,
                  ),
                ),
                if (!isRecess && faculty != null)
                  Text(
                    'Faculty: ${faculty.name} (${faculty.shortCode})',
                    style: TextStyle(fontSize: 12, color: sb.mutedTextColor),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Delete slot',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: sb.mutedTextColor,
                  ),
                  onPressed: () async {
                    await store.deleteTimetableEntry(entry.id);
                    await _loadEntries(viewingTt.id);
                  },
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: sb.mutedTextColor,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWeeklyView(
    BuildContext context,
    SafeBunkStore store,
    Timetable viewingTt,
  ) {
    final sb = context.sbTheme;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: 7,
      itemBuilder: (context, idx) {
        final day = idx + 1;
        final items = _entries
            .where((e) => e.dayOfWeek == day)
            .toList()
          ..sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      TimeUtils.dayName(day),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedDay = day;
                          _weeklyMode = false;
                        });
                      },
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit Day'),
                    ),
                  ],
                ),
                if (items.isEmpty)
                  Text(
                    'No classes scheduled',
                    style: TextStyle(fontSize: 12.5, color: sb.mutedTextColor),
                  )
                else
                  ...items.map((entry) {
                    final subject = entry.subjectId != null
                        ? store.subjectMap[entry.subjectId]
                        : null;
                    final sf = entry.subjectFacultyId != null
                        ? store.subjectFacultyMap[entry.subjectFacultyId]
                        : null;
                    final fac =
                        sf != null ? store.facultyMap[sf.facultyId] : null;
                    final title = entry.entryType == TimetableEntryType.recess
                        ? (entry.titleOverride.isNotEmpty
                            ? entry.titleOverride
                            : 'Break / Recess')
                        : (subject?.name ?? entry.titleOverride);
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 124,
                            child: Text(
                              TimeUtils.formatTimeRange(
                                entry.startTimeMinutes,
                                entry.endTimeMinutes,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: sb.mutedTextColor,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '$title${fac != null ? ' (${fac.shortCode.isNotEmpty ? fac.shortCode : fac.name})' : ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showTimetableManagerSheet(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final currentStore = ctx.watch<SafeBunkStore>();
          final sb = ctx.sbTheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Timetable Versions',
                            style: Theme.of(ctx).textTheme.titleLarge,
                          ),
                          Text(
                            'Only one timetable is active at a time. Switching never alters historical attendance.',
                            style: TextStyle(
                              fontSize: 12,
                              color: sb.mutedTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _showCreateTimetableDialog(context, store);
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: currentStore.timetables.length,
                    itemBuilder: (_, index) {
                      final tt = currentStore.timetables[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            '${tt.name} (v${tt.version})',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            tt.isActive
                                ? 'Currently Active'
                                : tt.isArchived
                                    ? 'Archived'
                                    : 'Saved Version',
                            style: TextStyle(
                              color: tt.isActive
                                  ? sb.safeColor
                                  : sb.mutedTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            _loadEntries(tt.id);
                          },
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              switch (action) {
                                case 'activate':
                                  await store.activateTimetable(tt.id);
                                  await _loadEntries(tt.id);
                                case 'duplicate':
                                  final copy =
                                      await store.duplicateTimetable(tt.id);
                                  await _loadEntries(copy.id);
                                case 'rename':
                                  await _showRenameTimetableDialog(
                                    context,
                                    store,
                                    tt,
                                  );
                                case 'archive':
                                  await store.archiveTimetable(
                                    tt.id,
                                    !tt.isArchived,
                                  );
                                case 'delete':
                                  await store.deleteTimetable(tt.id);
                                  await _syncActive();
                              }
                            },
                            itemBuilder: (_) => [
                              if (!tt.isActive)
                                const PopupMenuItem(
                                  value: 'activate',
                                  child: Text('Activate Timetable'),
                                ),
                              const PopupMenuItem(
                                value: 'duplicate',
                                child: Text('Duplicate Version'),
                              ),
                              const PopupMenuItem(
                                value: 'rename',
                                child: Text('Rename'),
                              ),
                              PopupMenuItem(
                                value: 'archive',
                                child: Text(
                                  tt.isArchived ? 'Unarchive' : 'Archive',
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete Template'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showCreateTimetableDialog(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool activate = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Create Timetable'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Timetable Name *',
                  hintText: 'e.g., Mid-Sem Revised Schedule',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activate immediately'),
                value: activate,
                onChanged: (v) => setDlg(() => activate = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final created = await store.createTimetable(
                  name: nameCtrl.text,
                  description: descCtrl.text,
                  activateImmediately: activate,
                );
                await _loadEntries(created.id);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRenameTimetableDialog(
    BuildContext context,
    SafeBunkStore store,
    Timetable timetable,
  ) async {
    final ctrl = TextEditingController(text: timetable.name);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Timetable'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'New Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await store.renameTimetable(timetable, ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEntryEditorDialog(
    BuildContext context,
    SafeBunkStore store,
    Timetable timetable,
    int dayOfWeek, {
    TimetableEntry? existing,
  }) async {
    TimetableEntryType type = existing?.entryType ??
        (store.subjects.isEmpty
            ? TimetableEntryType.recess
            : TimetableEntryType.theory);
    String? subjectId = existing?.subjectId ??
        (store.subjects.isNotEmpty ? store.subjects.first.id : null);
    String? sfId = existing?.subjectFacultyId;
    int startMinutes = existing?.startTimeMinutes ?? (8 * 60 + 30);
    int endMinutes = existing?.endTimeMinutes ?? (9 * 60 + 30);
    final titleCtrl = TextEditingController(text: existing?.titleOverride ?? '');
    final roomCtrl = TextEditingController(text: existing?.roomNumber ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String? errorMessage;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final sfOptions = subjectId != null
              ? store.subjectFaculties
                  .where((sf) =>
                      sf.subjectId == subjectId &&
                      ((type == TimetableEntryType.lab &&
                              sf.role == LectureType.lab) ||
                          (type == TimetableEntryType.theory &&
                              sf.role == LectureType.theory) ||
                          type == TimetableEntryType.recess))
                  .toList()
              : <SubjectFaculty>[];

          if (sfId != null && !sfOptions.any((e) => e.id == sfId)) {
            sfId = null;
          }

          return AlertDialog(
            title: Text(
              existing == null
                  ? 'Add Slot (${TimeUtils.dayName(dayOfWeek)})'
                  : 'Edit Slot (${TimeUtils.dayName(dayOfWeek)})',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<TimetableEntryType>(
                    segments: const [
                      ButtonSegment(
                        value: TimetableEntryType.theory,
                        label: Text('Theory'),
                      ),
                      ButtonSegment(
                        value: TimetableEntryType.lab,
                        label: Text('Lab'),
                      ),
                      ButtonSegment(
                        value: TimetableEntryType.recess,
                        label: Text('Break'),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setDlg(() {
                      type = s.first;
                      sfId = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  if (type == TimetableEntryType.recess)
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Break / Recess Label',
                        hintText: 'e.g., Lunch Break',
                      ),
                    )
                  else if (store.subjects.isEmpty)
                    const Text('Add a subject first to schedule lectures.')
                  else ...[
                    DropdownButtonFormField<String>(
                      initialValue: subjectId,
                      decoration: const InputDecoration(labelText: 'Subject'),
                      items: store.subjects
                          .map((s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name),
                              ))
                          .toList(),
                      onChanged: (v) => setDlg(() {
                        subjectId = v;
                        sfId = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: sfId,
                      decoration: const InputDecoration(
                        labelText: 'Faculty / Lab Batch',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Unassigned / Any'),
                        ),
                        ...sfOptions.map((sf) {
                          final fac = store.facultyMap[sf.facultyId];
                          return DropdownMenuItem<String?>(
                            value: sf.id,
                            child: Text(
                              sf.labName.isNotEmpty
                                  ? '${sf.labName} (${fac?.shortCode ?? ''})'
                                  : '${fac?.name ?? 'Faculty'} (${fac?.shortCode ?? ''})',
                            ),
                          );
                        }),
                      ],
                      onChanged: (v) => setDlg(() {
                        sfId = v;
                        if (v != null && roomCtrl.text.isEmpty) {
                          final pickedSf = store.subjectFacultyMap[v];
                          if (pickedSf != null &&
                              pickedSf.roomNumber.isNotEmpty) {
                            roomCtrl.text = pickedSf.roomNumber;
                          }
                        }
                      }),
                    ),
                    if (subjectId != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () async {
                            final subj = store.subjectMap[subjectId];
                            if (subj == null) return;
                            final mapped = await MapFacultySubjectDialog.show(
                              ctx,
                              initialSubject: subj,
                              initialRole: type == TimetableEntryType.lab
                                  ? LectureType.lab
                                  : LectureType.theory,
                            );
                            if (mapped != null && ctx.mounted) {
                              setDlg(() {
                                sfId = mapped.id;
                                if (roomCtrl.text.isEmpty &&
                                    mapped.roomNumber.isNotEmpty) {
                                  roomCtrl.text = mapped.roomNumber;
                                }
                              });
                            }
                          },
                          icon: const Icon(Icons.person_add_alt_1_rounded,
                              size: 16),
                          label: Text(
                            sfOptions.isEmpty
                                ? 'Map ${type.label} Faculty'
                                : 'Add Another ${type.label} Faculty',
                          ),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: startMinutes ~/ 60,
                                minute: startMinutes % 60,
                              ),
                            );
                            if (picked != null) {
                              setDlg(() {
                                startMinutes = picked.hour * 60 + picked.minute;
                              });
                            }
                          },
                          child: Text(TimeUtils.formatMinutes(startMinutes)),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('to'),
                      ),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: endMinutes ~/ 60,
                                minute: endMinutes % 60,
                              ),
                            );
                            if (picked != null) {
                              setDlg(() {
                                endMinutes = picked.hour * 60 + picked.minute;
                              });
                            }
                          },
                          child: Text(TimeUtils.formatMinutes(endMinutes)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (type != TimetableEntryType.recess) ...[
                    TextField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Classroom / Lab Number',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Optional Description',
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorMessage!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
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
                  if (type != TimetableEntryType.recess && subjectId == null) {
                    setDlg(() => errorMessage = 'Select a subject.');
                    return;
                  }
                  final now = DateTime.now();
                  final entry = TimetableEntry(
                    id: existing?.id ?? store.repository.newId(),
                    timetableId: timetable.id,
                    dayOfWeek: dayOfWeek,
                    entryType: type,
                    subjectId:
                        type == TimetableEntryType.recess ? null : subjectId,
                    subjectFacultyId:
                        type == TimetableEntryType.recess ? null : sfId,
                    titleOverride: titleCtrl.text.trim(),
                    startTimeMinutes: startMinutes,
                    endTimeMinutes: endMinutes,
                    roomNumber: roomCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    sortOrder: existing?.sortOrder ?? _entries.length,
                    createdAt: existing?.createdAt ?? now,
                    updatedAt: now,
                  );
                  try {
                    await store.saveTimetableEntry(entry);
                    await _loadEntries(timetable.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    setDlg(() => errorMessage = e.toString());
                  }
                },
                child: const Text('Save Slot'),
              ),
            ],
          );
        },
      ),
    );
  }
}
