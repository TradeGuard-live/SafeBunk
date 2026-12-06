import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/safebunk_store.dart';
import '../services/pdf_export_service.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/status_pill.dart';
import 'note_editor_screen.dart';
import 'pdf_preview_screen.dart';

enum NotesGroupBy { subject, faculty, date, lectureNumber }

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _searchQuery = '';
  NotesGroupBy _groupBy = NotesGroupBy.subject;
  String _filter = 'all'; // all, favorites, important
  bool _selectionMode = false;
  final Set<String> _selectedNoteIds = {};

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    final lectureMap = {for (final l in store.lectures) l.id: l};
    final subjectMap = store.subjectMap;
    final sfMap = store.subjectFacultyMap;
    final facultyMap = store.facultyMap;

    final filtered = store.notes.where((note) {
      if (_filter == 'favorites' && !note.isFavorite) return false;
      if (_filter == 'important' && !note.isImportant) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final lec = lectureMap[note.lectureId];
        final subj = subjectMap[note.subjectId];
        final sf = note.subjectFacultyId != null
            ? sfMap[note.subjectFacultyId]
            : null;
        final fac = sf != null ? facultyMap[sf.facultyId] : null;
        final haystack = [
          note.title,
          note.plainText,
          subj?.name ?? '',
          fac?.name ?? '',
          lec?.subjectNameSnapshot ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    // Group notes
    final grouped = <String, List<LectureNote>>{};
    for (final note in filtered) {
      final lec = lectureMap[note.lectureId];
      final subj = subjectMap[note.subjectId];
      final sf =
          note.subjectFacultyId != null ? sfMap[note.subjectFacultyId] : null;
      final fac = sf != null ? facultyMap[sf.facultyId] : null;

      final key = switch (_groupBy) {
        NotesGroupBy.subject =>
          subj?.name ?? lec?.subjectNameSnapshot ?? 'Subject',
        NotesGroupBy.faculty =>
          fac?.name ?? lec?.facultyNameSnapshot ?? 'Unassigned Faculty',
        NotesGroupBy.date => lec != null
            ? TimeUtils.formatDisplayDate(lec.date)
            : DateFormat('dd MMM yyyy').format(note.updatedAt),
        NotesGroupBy.lectureNumber =>
          'Lecture #${lec?.lectureNumber ?? 1}',
      };
      grouped.putIfAbsent(key, () => []).add(note);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lecture Notes'),
        actions: [
          if (store.notes.isNotEmpty)
            IconButton(
              tooltip: _selectionMode ? 'Cancel Selection' : 'Select for PDF',
              icon: Icon(
                _selectionMode
                    ? Icons.close_rounded
                    : Icons.picture_as_pdf_outlined,
              ),
              onPressed: () {
                setState(() {
                  _selectionMode = !_selectionMode;
                  _selectedNoteIds.clear();
                });
              },
            ),
          PopupMenuButton<String>(
            tooltip: 'Export Options',
            onSelected: (action) => _handleQuickExport(context, store, action),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'export_all',
                child: Text('Export All Filtered Notes (PDF)'),
              ),
              const PopupMenuItem(
                value: 'export_by_subject',
                child: Text('Export Subject Notes (PDF)'),
              ),
              const PopupMenuItem(
                value: 'export_by_faculty',
                child: Text('Export Faculty Notes (PDF)'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: _selectionMode && _selectedNoteIds.isNotEmpty
          ? FloatingActionButton.extended(
              heroTag: 'fab_notes_pdf',
              onPressed: () {
                final chosen = store.notes
                    .where((n) => _selectedNoteIds.contains(n.id))
                    .toList();
                _openPdfPreview(
                  context,
                  store,
                  title: 'Selected Lecture Notes (${chosen.length})',
                  subtitle: 'Custom Multi-Lecture PDF Export',
                  notes: chosen,
                );
              },
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text('Export PDF (${_selectedNoteIds.length})'),
            )
          : FloatingActionButton.extended(
              heroTag: 'fab_notes_new',
              onPressed: () => _pickLectureAndCreateNote(context, store),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Note'),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search notes, topics, subjects, faculties...',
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('All (${store.notes.length})'),
                  selected: _filter == 'all',
                  onSelected: (_) => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Favourites'),
                  selected: _filter == 'favorites',
                  onSelected: (_) => setState(() => _filter = 'favorites'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Important'),
                  selected: _filter == 'important',
                  onSelected: (_) => setState(() => _filter = 'important'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Group by:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: sb.mutedTextColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _GroupChip(
                        label: 'Subject',
                        selected: _groupBy == NotesGroupBy.subject,
                        onTap: () =>
                            setState(() => _groupBy = NotesGroupBy.subject),
                      ),
                      _GroupChip(
                        label: 'Faculty',
                        selected: _groupBy == NotesGroupBy.faculty,
                        onTap: () =>
                            setState(() => _groupBy = NotesGroupBy.faculty),
                      ),
                      _GroupChip(
                        label: 'Date',
                        selected: _groupBy == NotesGroupBy.date,
                        onTap: () =>
                            setState(() => _groupBy = NotesGroupBy.date),
                      ),
                      _GroupChip(
                        label: 'Lecture #',
                        selected: _groupBy == NotesGroupBy.lectureNumber,
                        onTap: () => setState(
                            () => _groupBy = NotesGroupBy.lectureNumber),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.menu_book_outlined,
              title: store.notes.isEmpty
                  ? 'No lecture notes yet'
                  : 'No notes match your search',
              subtitle:
                  'Create rich lecture-wise notes with headings, bullet points, highlights, images, and PDF export.',
              actionLabel: 'Create Lecture Note',
              onAction: () => _pickLectureAndCreateNote(context, store),
            )
          else
            ...grouped.entries.map((group) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${group.key} (${group.value.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        TextButton.icon(
                          onPressed: () => _openPdfPreview(
                            context,
                            store,
                            title: '${group.key} Notes',
                            subtitle: 'SafeBunk Notes Export',
                            notes: group.value,
                          ),
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 16,
                          ),
                          label: const Text('Export'),
                        ),
                      ],
                    ),
                  ),
                  ...group.value.map((note) {
                    final lec = lectureMap[note.lectureId];
                    final subj = subjectMap[note.subjectId];
                    final isSelected = _selectedNoteIds.contains(note.id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: isSelected ? cs.primary : sb.cardBorderColor,
                          width: isSelected ? 1.8 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        onTap: _selectionMode
                            ? () {
                                setState(() {
                                  if (!_selectedNoteIds.add(note.id)) {
                                    _selectedNoteIds.remove(note.id);
                                  }
                                });
                              }
                            : () {
                                if (lec != null) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => NoteEditorScreen(
                                        lecture: lec,
                                        existingNote: note,
                                      ),
                                    ),
                                  );
                                }
                              },
                        leading: _selectionMode
                            ? Checkbox(
                                value: isSelected,
                                onChanged: (_) {
                                  setState(() {
                                    if (!_selectedNoteIds.add(note.id)) {
                                      _selectedNoteIds.remove(note.id);
                                    }
                                  });
                                },
                              )
                            : Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Color(subj?.colorValue ??
                                          cs.primary.toARGB32())
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    '#${lec?.lectureNumber ?? 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(subj?.colorValue ??
                                          cs.primary.toARGB32()),
                                    ),
                                  ),
                                ),
                              ),
                        title: Text(
                          note.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (note.plainText.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                note.plainText,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              '${subj?.shortName.isNotEmpty == true ? subj!.shortName : (subj?.name ?? '')}'
                              '${lec != null ? ' • ${TimeUtils.formatShortDate(lec.date)}' : ''}'
                              ' • Edited ${DateFormat('dd MMM').format(note.updatedAt)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: sb.mutedTextColor,
                              ),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                note.isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                color: note.isFavorite
                                    ? Colors.amber
                                    : sb.mutedTextColor,
                              ),
                              onPressed: () => store.toggleNoteFavorite(note),
                            ),
                            IconButton(
                              icon: Icon(
                                note.isImportant
                                    ? Icons.flag_rounded
                                    : Icons.flag_outlined,
                                color: note.isImportant
                                    ? sb.approachingColor
                                    : sb.mutedTextColor,
                              ),
                              onPressed: () => store.toggleNoteImportant(note),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            }),
        ],
      ),
    );
  }

  void _openPdfPreview(
    BuildContext context,
    SafeBunkStore store, {
    required String title,
    required String subtitle,
    required List<LectureNote> notes,
  }) {
    final lectureMap = {for (final l in store.lectures) l.id: l};
    final sfMap = store.subjectFacultyMap;
    final items = notes.map((n) {
      final sf =
          n.subjectFacultyId != null ? sfMap[n.subjectFacultyId] : null;
      return PdfNoteItem(
        note: n,
        lecture: lectureMap[n.lectureId],
        subject: store.subjectMap[n.subjectId],
        faculty: sf != null ? store.facultyMap[sf.facultyId] : null,
      );
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(
          title: title,
          fileName: 'safebunk_notes_export.pdf',
          buildPdf: () => PdfExportService.generateLectureNotesPdf(
            documentTitle: title,
            subtitle: subtitle,
            items: items,
          ),
        ),
      ),
    );
  }

  Future<void> _handleQuickExport(
    BuildContext context,
    SafeBunkStore store,
    String action,
  ) async {
    if (store.notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No notes available to export yet.')),
      );
      return;
    }
    if (action == 'export_all') {
      _openPdfPreview(
        context,
        store,
        title: '${store.activeSemester?.name ?? 'Semester'} Notes',
        subtitle: 'Complete Lecture Notes Bundle',
        notes: store.notes,
      );
      return;
    }

    if (action == 'export_by_subject' && store.subjects.isNotEmpty) {
      final picked = await showDialog<Subject>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Select Subject to Export'),
          children: store.subjects
              .map((s) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, s),
                    child: Text(s.name),
                  ))
              .toList(),
        ),
      );
      if (picked != null && context.mounted) {
        final subjNotes =
            store.notes.where((n) => n.subjectId == picked.id).toList();
        _openPdfPreview(
          context,
          store,
          title: '${picked.name} — Notes',
          subtitle: 'Subject Lecture Notes Export',
          notes: subjNotes,
        );
      }
      return;
    }

    if (action == 'export_by_faculty' && store.faculties.isNotEmpty) {
      final picked = await showDialog<Faculty>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Select Faculty to Export'),
          children: store.faculties
              .map((f) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, f),
                    child: Text(f.name),
                  ))
              .toList(),
        ),
      );
      if (picked != null && context.mounted) {
        final matchingSfIds = store.subjectFaculties
            .where((sf) => sf.facultyId == picked.id)
            .map((sf) => sf.id)
            .toSet();
        final facNotes = store.notes
            .where((n) => matchingSfIds.contains(n.subjectFacultyId))
            .toList();
        if (!context.mounted) return;
        _openPdfPreview(
          context,
          store,
          title: '${picked.name} — Lecture Notes',
          subtitle: 'Faculty-wise Notes Export',
          notes: facNotes,
        );
      }
    }
  }

  Future<void> _pickLectureAndCreateNote(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    if (store.lectures.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Schedule or log a lecture first to attach lecture-wise notes.',
          ),
        ),
      );
      return;
    }

    final recent = store.allLectureDetails.take(25).toList();
    final picked = await showModalBottomSheet<Lecture>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Lecture for Note',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: recent.length,
                itemBuilder: (_, idx) {
                  final d = recent[idx];
                  return ListTile(
                    title: Text(
                      '${d.displaySubjectName} • Lecture #${d.lecture.lectureNumber}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${TimeUtils.formatDisplayDate(d.lecture.date)} • ${d.displayFacultyName}',
                    ),
                    onTap: () => Navigator.pop(ctx, d.lecture),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (picked != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NoteEditorScreen(lecture: picked),
        ),
      );
    }
  }
}

class _GroupChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GroupChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        visualDensity: VisualDensity.compact,
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
