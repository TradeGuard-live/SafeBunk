import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../widgets/faculty_crud_dialogs.dart';
import '../widgets/status_pill.dart';
import '../widgets/subject_attendance_card.dart';
import '../widgets/what_if_simulator_sheet.dart';
import 'subject_detail_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  int _activeSegment = 0; // 0 = Subjects, 1 = Faculties
  String _searchQuery = '';
  String _filter = 'all'; // all, safe, below

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    final summaries = store.subjectSummaries.where((s) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = s.subject.name.toLowerCase().contains(q) ||
            s.subject.shortName.toLowerCase().contains(q);
        if (!matchName) return false;
      }
      if (_filter == 'safe') return s.overallStats.isEligible;
      if (_filter == 'below') {
        return !s.overallStats.isEligible && s.overallStats.conducted > 0;
      }
      return true;
    }).toList();

    final faculties = store.faculties.where((f) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return f.name.toLowerCase().contains(q) ||
          f.shortCode.toLowerCase().contains(q) ||
          f.department.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subjects & Faculties'),
        actions: [
          if (store.subjects.isNotEmpty)
            IconButton(
              tooltip: 'Map Faculty with Subject',
              icon: const Icon(Icons.link_rounded),
              onPressed: () => MapFacultySubjectDialog.show(context),
            ),
          if (_activeSegment == 0 && store.archivedSubjects.isNotEmpty)
            IconButton(
              tooltip: 'Archived Subjects',
              icon: const Icon(Icons.inventory_2_outlined),
              onPressed: () => _showArchivedSubjectsSheet(context, store),
            ),
          IconButton(
            tooltip: _activeSegment == 0 ? 'Add Subject' : 'Add Faculty',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () {
              if (_activeSegment == 0) {
                SubjectFormDialog.show(context);
              } else {
                FacultyFormDialog.show(context);
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_subjects',
        onPressed: () {
          if (_activeSegment == 0) {
            SubjectFormDialog.show(context);
          } else {
            FacultyFormDialog.show(context);
          }
        },
        icon: Icon(
          _activeSegment == 0 ? Icons.add_rounded : Icons.person_add_rounded,
        ),
        label: Text(_activeSegment == 0 ? 'New Subject' : 'New Faculty'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
        children: [
          SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: Text('Subjects (${store.subjects.length})'),
              ),
              ButtonSegment(
                value: 1,
                icon: const Icon(Icons.groups_rounded, size: 18),
                label: Text('Faculties (${store.faculties.length})'),
              ),
            ],
            selected: {_activeSegment},
            onSelectionChanged: (sel) {
              setState(() {
                _activeSegment = sel.first;
                _searchQuery = '';
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: _activeSegment == 0
                  ? 'Search subjects by name or code...'
                  : 'Search faculties by name, code, or department...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () => setState(() => _searchQuery = ''),
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 10),
          if (_activeSegment == 0) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text('All (${store.subjectSummaries.length})'),
                    selected: _filter == 'all',
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Safe / Eligible'),
                    selected: _filter == 'safe',
                    onSelected: (_) => setState(() => _filter = 'safe'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Needs Recovery'),
                    selected: _filter == 'below',
                    onSelected: (_) => setState(() => _filter = 'below'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (summaries.isEmpty)
              EmptyStateView(
                icon: Icons.menu_book_rounded,
                title: store.subjects.isEmpty
                    ? 'No subjects created yet'
                    : 'No matching subjects',
                subtitle: store.subjects.isEmpty
                    ? 'Add subjects with custom colors, targets, multiple theory faculties, and lab batches.'
                    : 'Try adjusting your search or filter.',
                actionLabel: store.subjects.isEmpty ? 'Add Subject' : null,
                onAction: store.subjects.isEmpty
                    ? () => SubjectFormDialog.show(context)
                    : null,
                secondaryLabel:
                    store.subjects.isEmpty ? 'Load Sample Semester' : null,
                onSecondary: store.subjects.isEmpty
                    ? () => store.seedDemoSemesterData()
                    : null,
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
                    onArchiveOrDelete: () =>
                        _confirmSubjectDelete(context, store, summary.subject),
                  ),
                ),
              ),
          ] else ...[
            const SizedBox(height: 4),
            if (faculties.isEmpty)
              EmptyStateView(
                icon: Icons.groups_rounded,
                title: store.faculties.isEmpty
                    ? 'No faculties added yet'
                    : 'No matching faculties',
                subtitle:
                    'Add faculty members and map them to Theory or Lab roles across one or multiple subjects.',
                actionLabel:
                    store.faculties.isEmpty ? 'Add First Faculty' : null,
                onAction: store.faculties.isEmpty
                    ? () => FacultyFormDialog.show(context)
                    : null,
              )
            else
              ...faculties.map((faculty) {
                final teachingLinks = store.subjectFaculties
                    .where((sf) => sf.facultyId == faculty.id)
                    .toList();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: sb.accentSoftColor,
                                child: Text(
                                  faculty.shortCode.isNotEmpty
                                      ? faculty.shortCode
                                      : faculty.name
                                          .substring(0, 1)
                                          .toUpperCase(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: cs.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      faculty.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (faculty.department.isNotEmpty ||
                                        faculty.email.isNotEmpty)
                                      Text(
                                        [
                                          if (faculty.department.isNotEmpty)
                                            faculty.department,
                                          if (faculty.email.isNotEmpty)
                                            faculty.email,
                                        ].join(' • '),
                                        style: TextStyle(
                                          fontSize: 12.2,
                                          color: sb.mutedTextColor,
                                        ),
                                      ),
                                    if (faculty.notes.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 3),
                                        child: Text(
                                          faculty.notes,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: sb.mutedTextColor,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit Faculty',
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () => FacultyFormDialog.show(
                                  context,
                                  existing: faculty,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete Faculty',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: cs.error,
                                ),
                                onPressed: () =>
                                    FacultyFormDialog.confirmAndDelete(
                                  context,
                                  faculty,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (teachingLinks.isEmpty)
                            Text(
                              'Not mapped to any subject yet.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: sb.mutedTextColor,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: teachingLinks.map((sf) {
                                final subj = store.subjectMap[sf.subjectId];
                                final subjCol = Color(
                                  subj?.colorValue ?? cs.primary.toARGB32(),
                                );
                                final subjLabel =
                                    subj?.shortName.isNotEmpty == true
                                        ? subj!.shortName
                                        : (subj?.name ?? 'Subject');
                                final roleLabel = sf.role == LectureType.lab &&
                                        sf.labName.isNotEmpty
                                    ? sf.labName
                                    : sf.role.label;
                                final roomLabel = sf.roomNumber.isNotEmpty
                                    ? ' • ${sf.roomNumber}'
                                    : '';

                                return InputChip(
                                  avatar: CircleAvatar(
                                    backgroundColor: subjCol,
                                    radius: 6,
                                  ),
                                  label: Text(
                                    '$subjLabel ($roleLabel$roomLabel)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: () => MapFacultySubjectDialog.show(
                                    context,
                                    existingMapping: sf,
                                  ),
                                  onDeleted: () =>
                                      store.removeSubjectFaculty(sf.id),
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: store.subjects.isEmpty
                                  ? null
                                  : () => MapFacultySubjectDialog.show(
                                        context,
                                        initialFaculty: faculty,
                                      ),
                              icon: const Icon(Icons.add_link_rounded, size: 18),
                              label: const Text('Map to Subject'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmSubjectDelete(
    BuildContext context,
    SafeBunkStore store,
    Subject subject,
  ) async {
    final hasLectures =
        store.lectures.any((l) => l.subjectId == subject.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(hasLectures ? 'Archive ${subject.name}?' : 'Delete ${subject.name}?'),
        content: Text(
          hasLectures
              ? 'This subject has conducted lecture history. SafeBunk will archive it so attendance records and lecture notes remain preserved.'
              : 'No lectures have been recorded for this subject yet. It will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(hasLectures ? 'Archive' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final hardDeleted = await store.deleteOrArchiveSubject(subject.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              hardDeleted
                  ? '${subject.name} deleted.'
                  : '${subject.name} archived safely to preserve attendance & notes.',
            ),
          ),
        );
      }
    }
  }

  void _showArchivedSubjectsSheet(
    BuildContext context,
    SafeBunkStore store,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Archived Subjects',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            ...store.archivedSubjects.map(
              (s) => ListTile(
                leading: CircleAvatar(backgroundColor: Color(s.colorValue)),
                title: Text(s.name),
                trailing: TextButton(
                  onPressed: () async {
                    await store.restoreArchivedSubject(s);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Restore'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectFacultySlotDraft {
  static const String createNewSentinel = '__new__';

  final LectureType role;
  final String? existingMappingId;
  String? selectedValue; // null = none, createNewSentinel = new, or faculty.id
  final TextEditingController nameCtrl;
  final TextEditingController codeCtrl;
  final TextEditingController roomCtrl;
  final TextEditingController labNameCtrl;

  _SubjectFacultySlotDraft({
    required this.role,
    this.existingMappingId,
    this.selectedValue,
    String initialName = '',
    String initialCode = '',
    String initialRoom = '',
    String initialLabName = '',
  })  : nameCtrl = TextEditingController(text: initialName),
        codeCtrl = TextEditingController(text: initialCode),
        roomCtrl = TextEditingController(text: initialRoom),
        labNameCtrl = TextEditingController(text: initialLabName);

  factory _SubjectFacultySlotDraft.fromExisting(SubjectFaculty sf) {
    return _SubjectFacultySlotDraft(
      role: sf.role,
      existingMappingId: sf.id,
      selectedValue: sf.facultyId,
      initialRoom: sf.roomNumber,
      initialLabName: sf.labName,
    );
  }

  void dispose() {
    nameCtrl.dispose();
    codeCtrl.dispose();
    roomCtrl.dispose();
    labNameCtrl.dispose();
  }
}

class SubjectFormDialog {
  static Future<Subject?> show(
    BuildContext context, {
    Subject? existing,
  }) async {
    final store = context.read<SafeBunkStore>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final shortCtrl = TextEditingController(text: existing?.shortName ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    int selectedColor = existing?.colorValue ??
        SafeBunkThemes.subjectColorPalette[
                store.subjects.length % SafeBunkThemes.subjectColorPalette.length]
            .toARGB32();
    bool useCustomTarget = existing?.targetPercentage != null;
    double customTarget =
        existing?.targetPercentage ?? store.appSettings.defaultTargetPercentage;
    String? validationError;

    final existingLinks = existing == null
        ? <SubjectFaculty>[]
        : store.subjectFaculties
            .where((sf) => sf.subjectId == existing.id)
            .toList();
    final existingTheory = existingLinks
        .where((sf) => sf.role == LectureType.theory)
        .toList();
    final existingLabs =
        existingLinks.where((sf) => sf.role == LectureType.lab).toList();

    final slots = <_SubjectFacultySlotDraft>[
      ...existingTheory.map(_SubjectFacultySlotDraft.fromExisting),
      for (int i = existingTheory.length; i < 2; i++)
        _SubjectFacultySlotDraft(role: LectureType.theory),
      ...existingLabs.map(_SubjectFacultySlotDraft.fromExisting),
      if (existingLabs.isEmpty) _SubjectFacultySlotDraft(role: LectureType.lab),
    ];

    String? validateSlots() {
      final seenExisting = <String>{};
      for (final slot in slots) {
        if (slot.selectedValue == _SubjectFacultySlotDraft.createNewSentinel) {
          if (slot.nameCtrl.text.trim().isEmpty) {
            return 'Enter faculty name for new ${slot.role == LectureType.lab ? 'Lab' : 'Lecture'} slot or set it to None.';
          }
        } else if (slot.selectedValue != null) {
          final key =
              '${slot.role.value}:${slot.selectedValue}:${slot.labNameCtrl.text.trim().toLowerCase()}';
          if (!seenExisting.add(key)) {
            return 'Same faculty cannot be assigned twice to the same ${slot.role == LectureType.lab ? 'Lab' : 'Lecture'} role.';
          }
        }
      }
      return null;
    }

    Future<void> applySlotAssignments(Subject subject) async {
      for (final slot in slots) {
        if (slot.selectedValue == null) {
          if (slot.existingMappingId != null) {
            await store.removeSubjectFaculty(slot.existingMappingId!);
          }
        } else if (slot.selectedValue ==
            _SubjectFacultySlotDraft.createNewSentinel) {
          await store.assignFacultyToSubject(
            existingLinkId: slot.existingMappingId,
            subjectId: subject.id,
            newFacultyName: slot.nameCtrl.text,
            newFacultyCode: slot.codeCtrl.text,
            role: slot.role,
            labName: slot.labNameCtrl.text,
            roomNumber: slot.roomCtrl.text,
          );
        } else {
          await store.saveSubjectFacultyMapping(
            id: slot.existingMappingId,
            subjectId: subject.id,
            facultyId: slot.selectedValue!,
            role: slot.role,
            labName: slot.labNameCtrl.text,
            roomNumber: slot.roomCtrl.text,
          );
        }
      }
    }

    final result = await showDialog<Subject>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final theorySlots = slots
              .where((s) => s.role == LectureType.theory)
              .toList();
          final labSlots =
              slots.where((s) => s.role == LectureType.lab).toList();

          Widget buildSlotRow(_SubjectFacultySlotDraft slot, String label) {
            final isCreateNew =
                slot.selectedValue == _SubjectFacultySlotDraft.createNewSentinel;
            final dropdownValue = slot.selectedValue != null &&
                    slot.selectedValue !=
                        _SubjectFacultySlotDraft.createNewSentinel &&
                    !store.faculties.any((f) => f.id == slot.selectedValue)
                ? null
                : slot.selectedValue;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(ctx)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String?>(
                    initialValue: dropdownValue,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: label,
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None / Skip'),
                      ),
                      const DropdownMenuItem<String?>(
                        value: _SubjectFacultySlotDraft.createNewSentinel,
                        child: Text('+ Add New Faculty'),
                      ),
                      ...store.faculties.map(
                        (f) => DropdownMenuItem<String?>(
                          value: f.id,
                          child: Text(
                            f.shortCode.isNotEmpty
                                ? '${f.name} (${f.shortCode})'
                                : f.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) => setDlg(() => slot.selectedValue = v),
                  ),
                  if (isCreateNew) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: slot.nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Faculty Name *',
                              hintText: 'e.g., Prof. A. K. Shah',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: slot.codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Code',
                              hintText: 'AKS',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (slot.selectedValue != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (slot.role == LectureType.lab) ...[
                          Expanded(
                            child: TextField(
                              controller: slot.labNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Lab / Batch',
                                hintText: 'Batch A',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: TextField(
                            controller: slot.roomCtrl,
                            decoration: InputDecoration(
                              labelText: slot.role == LectureType.lab
                                  ? 'Lab Room'
                                  : 'Classroom',
                              hintText: slot.role == LectureType.lab
                                  ? 'LAB-2'
                                  : 'CR-301',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }

          return AlertDialog(
          title: Text(existing == null ? 'Create Subject' : 'Edit Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subject Name *',
                    hintText: 'e.g., Computer Networks',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: shortCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Short Name / Code',
                    hintText: 'e.g., CN',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Subject Color',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SafeBunkThemes.subjectColorPalette.map((c) {
                    final active = c.toARGB32() == selectedColor;
                    return InkWell(
                      onTap: () =>
                          setDlg(() => selectedColor = c.toARGB32()),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? Colors.black87 : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: active
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Custom Attendance Target'),
                  subtitle: Text(
                    useCustomTarget
                        ? '${customTarget.toStringAsFixed(0)}% for this subject'
                        : 'Uses global (${store.appSettings.defaultTargetPercentage.toStringAsFixed(0)}%)',
                  ),
                  value: useCustomTarget,
                  onChanged: (v) => setDlg(() => useCustomTarget = v),
                ),
                if (useCustomTarget)
                  Slider(
                    value: customTarget,
                    min: 50,
                    max: 100,
                    divisions: 50,
                    label: '${customTarget.toStringAsFixed(0)}%',
                    onChanged: (v) =>
                        setDlg(() => customTarget = v.roundToDouble()),
                  ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Faculties (Lecture & Lab)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setDlg(() {
                        slots.add(
                          _SubjectFacultySlotDraft(role: LectureType.theory),
                        );
                      }),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Lecture'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setDlg(() {
                        slots.add(
                          _SubjectFacultySlotDraft(role: LectureType.lab),
                        );
                      }),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Lab'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (int i = 0; i < theorySlots.length; i++)
                  buildSlotRow(
                    theorySlots[i],
                    'Lecture Faculty ${i + 1} (Optional)',
                  ),
                for (int i = 0; i < labSlots.length; i++)
                  buildSlotRow(
                    labSlots[i],
                    labSlots.length == 1
                        ? 'Lab Faculty (Optional)'
                        : 'Lab Faculty ${i + 1} (Optional)',
                  ),
                if (validationError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      validationError!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            if (existing == null)
              OutlinedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) {
                    setDlg(() => validationError = 'Subject name is required.');
                    return;
                  }
                  final slotError = validateSlots();
                  if (slotError != null) {
                    setDlg(() => validationError = slotError);
                    return;
                  }
                  final saved = await store.saveSubject(
                    name: nameCtrl.text,
                    shortName: shortCtrl.text,
                    colorValue: selectedColor,
                    targetPercentage: useCustomTarget ? customTarget : null,
                    description: descCtrl.text,
                  );
                  await applySlotAssignments(saved);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx, saved);
                  if (context.mounted) {
                    await MapFacultySubjectDialog.show(
                      context,
                      initialSubject: saved,
                    );
                  }
                },
                child: const Text('Save & Map More'),
              ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setDlg(() => validationError = 'Subject name is required.');
                  return;
                }
                final slotError = validateSlots();
                if (slotError != null) {
                  setDlg(() => validationError = slotError);
                  return;
                }
                final saved = await store.saveSubject(
                  id: existing?.id,
                  name: nameCtrl.text,
                  shortName: shortCtrl.text,
                  colorValue: selectedColor,
                  targetPercentage: useCustomTarget ? customTarget : null,
                  description: descCtrl.text,
                );
                await applySlotAssignments(saved);
                if (ctx.mounted) Navigator.pop(ctx, saved);
              },
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        );
        },
      ),
    );
    for (final slot in slots) {
      slot.dispose();
    }
    return result;
  }
}
