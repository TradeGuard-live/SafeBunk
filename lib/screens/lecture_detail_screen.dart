import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/status_pill.dart';

class LectureDetailScreen extends StatelessWidget {
  final String lectureId;

  const LectureDetailScreen({super.key, required this.lectureId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;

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

    return Scaffold(
      appBar: AppBar(
        title: Text('${detail.displaySubjectName} #${lec.lectureNumber}'),
        actions: [
          IconButton(
            tooltip: 'Delete Lecture',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Lecture?'),
                  content: const Text(
                    'This removes this lecture attendance record.',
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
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
                    '${detail.displayFacultyName} • ${lec.type.label}'
                    '${lec.roomNumber.isNotEmpty ? ' • ${lec.roomNumber}' : ''}',
                    style: TextStyle(color: sb.mutedTextColor),
                  ),
                  if (lec.topic.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Topic: ${lec.topic}'),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    'Attendance Status',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AttendanceStatus.values.map((s) {
                      return ChoiceChip(
                        label: Text(s.label),
                        selected: detail.status == s,
                        onSelected: (_) =>
                            store.markLectureAttendance(lec.id, s),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
