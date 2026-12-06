import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../services/pdf_export_service.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/status_pill.dart';
import 'note_editor_screen.dart';
import 'pdf_preview_screen.dart';

class LectureDetailScreen extends StatelessWidget {
  final String lectureId;

  const LectureDetailScreen({super.key, required this.lectureId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    final match = store.allLectureDetails.where(
      (d) => d.lecture.id == lectureId,
    );
    if (match.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lecture Details')),
        body: const Center(child: Text('Lecture not found.')),
      );
    }

    final detail = match.first;
    final lec = detail.lecture;
    final notes = store.notesForLecture(lectureId);

    return Scaffold(
      appBar: AppBar(
        title: Text('${detail.displaySubjectName} #${lec.lectureNumber}'),
        actions: [
          if (notes.isNotEmpty)
            IconButton(
              tooltip: 'Export Lecture Notes PDF',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PdfPreviewScreen(
                      title:
                          '${detail.displaySubjectName} Lecture #${lec.lectureNumber}',
                      fileName: 'lecture_${lec.lectureNumber}_notes.pdf',
                      buildPdf: () => PdfExportService.generateLectureNotesPdf(
                        documentTitle:
                            '${detail.displaySubjectName} — Lecture #${lec.lectureNumber}',
                        subtitle: TimeUtils.formatDisplayDate(lec.date),
                        items: notes
                            .map((n) => PdfNoteItem(
                                  note: n,
                                  lecture: lec,
                                  subject: detail.subject,
                                  faculty: detail.faculty,
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                );
              },
            ),
          IconButton(
            tooltip: 'Delete Lecture',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Lecture?'),
                  content: const Text(
                    'This removes this lecture record and any notes attached to it.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await store.deleteLecture(lec.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_lecture_detail',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => NoteEditorScreen(lecture: lec),
            ),
          );
        },
        icon: const Icon(Icons.note_add_rounded),
        label: const Text('Add Lecture Note'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          detail.displaySubjectName,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge.fromAttendanceStatus(context, detail.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${TimeUtils.formatDisplayDate(lec.date)} • ${TimeUtils.formatTimeRange(lec.startTimeMinutes, lec.endTimeMinutes)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: sb.mutedTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Faculty: ${detail.displayFacultyName} • ${lec.type.label}'
                    '${lec.roomNumber.isNotEmpty ? ' • Room ${lec.roomNumber}' : ''}',
                    style: TextStyle(color: sb.mutedTextColor),
                  ),
                  if (lec.topic.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Topic: ${lec.topic}'),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Update Attendance Status',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AttendanceStatus.values.map((s) {
                      final selected = detail.status == s;
                      return ChoiceChip(
                        label: Text(s.label),
                        selected: selected,
                        onSelected: (_) =>
                            store.markLectureAttendance(lec.id, s),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Lecture Notes (${notes.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (notes.isEmpty)
            EmptyStateView(
              icon: Icons.edit_note_rounded,
              title: 'No notes for Lecture #${lec.lectureNumber}',
              subtitle:
                  'Add rich notes with headings, bullets, highlights, images, or PDF attachments.',
              actionLabel: 'Write Note',
              onAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NoteEditorScreen(lecture: lec),
                  ),
                );
              },
            )
          else
            ...notes.map(
              (note) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NoteEditorScreen(
                          lecture: lec,
                          existingNote: note,
                        ),
                      ),
                    );
                  },
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          note.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (note.isImportant)
                        Icon(
                          Icons.flag_rounded,
                          size: 17,
                          color: sb.approachingColor,
                        ),
                      if (note.isFavorite)
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: Colors.amber,
                          ),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (note.plainText.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          note.plainText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'Updated ${DateFormat('dd MMM, hh:mm a').format(note.updatedAt)}'
                        '${note.attachments.isNotEmpty ? ' • ${note.attachments.length} attachment(s)' : ''}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: sb.mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: cs.error),
                    onPressed: () => store.deleteLectureNote(note.id),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
