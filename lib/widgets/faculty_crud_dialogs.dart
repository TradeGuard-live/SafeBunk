import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../providers/safebunk_store.dart';
import 'proxy_by_dialog.dart';

class FacultyFormDialog {
  static Future<Faculty?> show(
    BuildContext context, {
    Faculty? existing,
  }) async {
    final store = context.read<SafeBunkStore>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.shortCode ?? '');
    final deptCtrl = TextEditingController(text: existing?.department ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String? errorMsg;

    return showDialog<Faculty>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Create Faculty' : 'Edit Faculty'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Faculty Name *',
                    hintText: 'e.g., Prof. J. M. Patel',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Short Code',
                    hintText: 'e.g., JMP (auto-generated if blank)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deptCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Department (Optional)',
                    hintText: 'e.g., Computer Engineering',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email (Optional)',
                    hintText: 'faculty@college.edu',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes / Office Hours (Optional)',
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorMsg!,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.error,
                      fontWeight: FontWeight.w600,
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
                if (nameCtrl.text.trim().isEmpty) {
                  setDlg(() => errorMsg = 'Faculty name is required.');
                  return;
                }
                final saved = await store.saveFaculty(
                  id: existing?.id,
                  name: nameCtrl.text,
                  shortCode: codeCtrl.text,
                  department: deptCtrl.text,
                  email: emailCtrl.text,
                  notes: notesCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, saved);
              },
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<bool> confirmAndDelete(
    BuildContext context,
    Faculty faculty,
  ) async {
    final store = context.read<SafeBunkStore>();
    final linkCount = store.subjectFaculties
        .where((sf) => sf.facultyId == faculty.id)
        .length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${faculty.name}?'),
        content: Text(
          linkCount > 0
              ? 'This faculty is currently mapped to $linkCount subject role${linkCount == 1 ? '' : 's'}. Deleting will unmap those roles while preserving all past lecture attendance & notes snapshots.'
              : 'Are you sure you want to remove this faculty?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.deleteFaculty(faculty.id);
      return true;
    }
    return false;
  }
}

class MapFacultySubjectDialog {
  static Future<SubjectFaculty?> show(
    BuildContext context, {
    Subject? initialSubject,
    Faculty? initialFaculty,
    SubjectFaculty? existingMapping,
    LectureType? initialRole,
  }) async {
    final store = context.read<SafeBunkStore>();
    if (store.subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a subject first before mapping faculties.'),
        ),
      );
      return null;
    }

    Subject selectedSubject = existingMapping != null
        ? (store.subjectMap[existingMapping.subjectId] ?? store.subjects.first)
        : (initialSubject ?? store.subjects.first);

    bool createNewFaculty = store.faculties.isEmpty;
    Faculty? selectedFaculty = existingMapping != null
        ? store.facultyMap[existingMapping.facultyId]
        : (initialFaculty ??
            (store.faculties.isNotEmpty ? store.faculties.first : null));

    LectureType role =
        existingMapping?.role ?? initialRole ?? LectureType.theory;
    final newNameCtrl = TextEditingController();
    final newCodeCtrl = TextEditingController();
    final newDeptCtrl = TextEditingController();
    final labNameCtrl =
        TextEditingController(text: existingMapping?.labName ?? '');
    final roomCtrl =
        TextEditingController(text: existingMapping?.roomNumber ?? '');
    bool useCustomTarget = existingMapping?.targetPercentage != null;
    double customTarget = existingMapping?.targetPercentage ??
        selectedSubject.targetPercentage ??
        store.appSettings.defaultTargetPercentage;
    String? errorMsg;
    String? successMsg;
    SubjectFaculty? lastSaved;

    Future<SubjectFaculty?> saveCurrent(StateSetter setDlg) async {
      if (createNewFaculty && newNameCtrl.text.trim().isEmpty) {
        setDlg(() {
          errorMsg = 'Faculty name is required.';
          successMsg = null;
        });
        return null;
      }
      final targetFacultyId = createNewFaculty
          ? null
          : (selectedFaculty ?? store.faculties.first).id;

      if (targetFacultyId != null) {
        final duplicate = store.subjectFaculties.any((sf) =>
            sf.id != existingMapping?.id &&
            sf.subjectId == selectedSubject.id &&
            sf.facultyId == targetFacultyId &&
            sf.role == role &&
            sf.labName.trim().toLowerCase() ==
                labNameCtrl.text.trim().toLowerCase());
        if (duplicate) {
          setDlg(() {
            errorMsg =
                'This faculty is already mapped to ${selectedSubject.name} for ${role.label}.';
            successMsg = null;
          });
          return null;
        }
      }

      if (createNewFaculty) {
        return store.assignFacultyToSubject(
          existingLinkId: existingMapping?.id,
          subjectId: selectedSubject.id,
          newFacultyName: newNameCtrl.text,
          newFacultyCode: newCodeCtrl.text,
          newFacultyDepartment: newDeptCtrl.text,
          role: role,
          labName: labNameCtrl.text,
          roomNumber: roomCtrl.text,
          targetPercentage: useCustomTarget ? customTarget : null,
        );
      }
      return store.saveSubjectFacultyMapping(
        id: existingMapping?.id,
        subjectId: selectedSubject.id,
        facultyId: targetFacultyId!,
        role: role,
        labName: labNameCtrl.text,
        roomNumber: roomCtrl.text,
        targetPercentage: useCustomTarget ? customTarget : null,
      );
    }

    return showDialog<SubjectFaculty>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final currentLinks = store.subjectFaculties
              .where((sf) => sf.subjectId == selectedSubject.id)
              .toList();
          return AlertDialog(
          title: Text(
            existingMapping != null
                ? 'Edit Subject-Faculty Mapping'
                : 'Map Faculty with Subject',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<Subject>(
                  initialValue: selectedSubject,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: store.subjects
                      .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(
                              s.shortName.isNotEmpty
                                  ? '${s.name} (${s.shortName})'
                                  : s.name,
                            ),
                          ))
                      .toList(),
                  onChanged: initialSubject != null && existingMapping == null
                      ? null
                      : (v) {
                          if (v != null) {
                            setDlg(() => selectedSubject = v);
                          }
                        },
                ),
                if (currentLinks.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: currentLinks.map((sf) {
                      final fac = store.facultyMap[sf.facultyId];
                      final facName = fac?.shortCode.isNotEmpty == true
                          ? fac!.shortCode
                          : (fac?.name ?? 'Faculty');
                      final roleText = sf.role == LectureType.lab &&
                              sf.labName.trim().isNotEmpty
                          ? 'Lab: ${sf.labName}'
                          : (sf.role == LectureType.lab ? 'Lab' : 'Lecture');
                      return Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(
                          '$facName ($roleText)',
                          style: const TextStyle(fontSize: 11),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                SegmentedButton<LectureType>(
                  segments: const [
                    ButtonSegment(
                      value: LectureType.theory,
                      label: Text('Theory'),
                      icon: Icon(Icons.menu_book_rounded),
                    ),
                    ButtonSegment(
                      value: LectureType.lab,
                      label: Text('Lab'),
                      icon: Icon(Icons.science_rounded),
                    ),
                  ],
                  selected: {role},
                  onSelectionChanged: (s) => setDlg(() => role = s.first),
                ),
                const SizedBox(height: 12),
                if (store.faculties.isNotEmpty && initialFaculty == null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Create new faculty'),
                    subtitle: const Text(
                      'Turn off to select an existing faculty',
                    ),
                    value: createNewFaculty,
                    onChanged: (v) => setDlg(() => createNewFaculty = v),
                  ),
                if (!createNewFaculty && store.faculties.isNotEmpty)
                  DropdownButtonFormField<Faculty>(
                    initialValue: selectedFaculty ?? store.faculties.first,
                    decoration: const InputDecoration(labelText: 'Faculty'),
                    items: store.faculties
                        .map((f) => DropdownMenuItem(
                              value: f,
                              child: Text(
                                f.shortCode.isNotEmpty
                                    ? '${f.name} (${f.shortCode})'
                                    : f.name,
                              ),
                            ))
                        .toList(),
                    onChanged: initialFaculty != null && existingMapping == null
                        ? null
                        : (v) => setDlg(() => selectedFaculty = v),
                  )
                else ...[
                  TextField(
                    controller: newNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'New Faculty Name *',
                      hintText: 'e.g., Prof. J. M. Patel',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: newCodeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Short Code',
                      hintText: 'e.g., JMP',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: newDeptCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Department (Optional)',
                    ),
                  ),
                ],
                if (role == LectureType.lab) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: labNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Lab / Batch Name',
                      hintText: 'e.g., CN Network Lab (Batch A)',
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Classroom / Lab Number',
                    hintText: 'e.g., CR-301 or LAB-2',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Custom Attendance Target'),
                  subtitle: Text(
                    useCustomTarget
                        ? '${customTarget.toStringAsFixed(0)}% for this mapping'
                        : 'Inherits subject/global target',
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
                if (successMsg != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    successMsg!,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (errorMsg != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    errorMsg!,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, lastSaved),
              child: Text(lastSaved != null ? 'Done' : 'Cancel'),
            ),
            if (existingMapping == null)
              OutlinedButton(
                onPressed: () async {
                  final saved = await saveCurrent(setDlg);
                  if (saved == null || !ctx.mounted) return;
                  final mappedCount = store.subjectFaculties
                      .where((sf) => sf.subjectId == selectedSubject.id)
                      .length;
                  setDlg(() {
                    lastSaved = saved;
                    errorMsg = null;
                    successMsg =
                        'Mapped! ($mappedCount total for ${selectedSubject.shortName.isNotEmpty ? selectedSubject.shortName : selectedSubject.name})';
                    newNameCtrl.clear();
                    newCodeCtrl.clear();
                    newDeptCtrl.clear();
                    labNameCtrl.clear();
                    roomCtrl.clear();
                    createNewFaculty = store.faculties.isEmpty;
                    if (!createNewFaculty && store.faculties.isNotEmpty) {
                      final unmapped = store.faculties.where((f) =>
                          !store.subjectFaculties.any((sf) =>
                              sf.subjectId == selectedSubject.id &&
                              sf.facultyId == f.id &&
                              sf.role == role));
                      selectedFaculty = unmapped.isNotEmpty
                          ? unmapped.first
                          : store.faculties.first;
                    }
                  });
                },
                child: const Text('Map & Add Another'),
              ),
            FilledButton(
              onPressed: () async {
                final saved = await saveCurrent(setDlg);
                if (saved != null && ctx.mounted) Navigator.pop(ctx, saved);
              },
              child: Text(existingMapping != null ? 'Save Mapping' : 'Map'),
            ),
          ],
        );
        },
      ),
    );
  }
}

class QuickMarkSubjectHelper {
  static Future<void> markWithFacultyPicker(
    BuildContext context,
    SafeBunkStore store,
    Subject subject,
    AttendanceStatus status,
  ) async {
    final mappings = store.subjectFaculties
        .where((sf) => sf.subjectId == subject.id)
        .toList();

    if (mappings.isEmpty) {
      String proxyBy = '';
      if (status == AttendanceStatus.proxy) {
        final entered = await ProxyByDialog.show(context, store);
        if (entered == null) return;
        proxyBy = entered;
      }
      await store.quickMarkSubject(
        subject.id,
        status,
        proxyBy: proxyBy,
      );
      return;
    }

    if (mappings.length == 1) {
      String proxyBy = '';
      if (status == AttendanceStatus.proxy) {
        final entered = await ProxyByDialog.show(context, store);
        if (entered == null) return;
        proxyBy = entered;
      }
      await store.quickMarkSubject(
        subject.id,
        status,
        subjectFacultyId: mappings.first.id,
        proxyBy: proxyBy,
      );
      return;
    }

    final theoryMappings =
        mappings.where((sf) => sf.role == LectureType.theory).toList();
    final labMappings =
        mappings.where((sf) => sf.role == LectureType.lab).toList();
    final ordered = [...theoryMappings, ...labMappings];
    final summary = store.summaryForSubject(subject.id);

    final pickedId = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text(
                  'Mark ${status.label} — ${subject.name}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose which lecture or lab faculty conducted this session:',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                ...ordered.map((sf) {
                  final fac = store.facultyMap[sf.facultyId];
                  final isLab = sf.role == LectureType.lab;
                  final subtitleParts = <String>[
                    isLab
                        ? (sf.labName.isNotEmpty ? sf.labName : 'Lab')
                        : 'Lecture (Theory)',
                    if (sf.roomNumber.isNotEmpty) sf.roomNumber,
                  ];
                  final breakdown = summary == null
                      ? null
                      : [
                          ...summary.theoryBreakdowns,
                          ...summary.labBreakdowns,
                        ].cast<dynamic>().firstWhere(
                            (b) => b.subjectFaculty.id == sf.id,
                            orElse: () => null,
                          );
                  final pctLabel = breakdown == null ||
                          breakdown.stats.conducted == 0
                      ? '—%'
                      : '${breakdown.stats.percentage.toStringAsFixed(0)}%';
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    leading: CircleAvatar(
                      backgroundColor: isLab
                          ? cs.secondaryContainer
                          : cs.primaryContainer,
                      child: Icon(
                        isLab ? Icons.science_rounded : Icons.menu_book_rounded,
                        size: 18,
                        color: isLab
                            ? cs.onSecondaryContainer
                            : cs.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      fac?.name ?? 'Faculty',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(subtitleParts.join(' • ')),
                    trailing: Text(
                      pctLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, sf.id),
                  );
                }),
                const Divider(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  leading: CircleAvatar(
                    backgroundColor: cs.surfaceContainerHighest,
                    child: Icon(Icons.layers_rounded,
                        size: 18, color: cs.onSurfaceVariant),
                  ),
                  title: const Text('General / Unassigned'),
                  subtitle: const Text('Counts only toward subject total'),
                  onTap: () => Navigator.pop(ctx, '__general__'),
                ),
              ],
            ),
          ),
        ),
        );
      },
    );

    if (pickedId == null) return;
    String proxyBy = '';
    if (status == AttendanceStatus.proxy && context.mounted) {
      final entered = await ProxyByDialog.show(context, store);
      if (entered == null) return;
      proxyBy = entered;
    }
    await store.quickMarkSubject(
      subject.id,
      status,
      subjectFacultyId: pickedId == '__general__' ? null : pickedId,
      proxyBy: proxyBy,
    );
  }
}
