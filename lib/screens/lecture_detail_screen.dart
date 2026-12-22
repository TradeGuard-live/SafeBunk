import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/proxy_by_dialog.dart';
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
                      StatusBadge.fromAttendanceStatus(
                        context,
                        detail.status,
                        superMode: store.superModeEnabled,
                      ),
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
                    children: AttendanceStatus.visibleStatuses(
                      superMode: store.superModeEnabled,
                    ).map((s) {
                      return ChoiceChip(
                        label: Text(s.label),
                        selected: detail.status.displayStatus(
                              superMode: store.superModeEnabled,
                            ) ==
                            s,
                        onSelected: (_) async {
                          String proxyBy = '';
                          if (s == AttendanceStatus.proxy) {
                            final entered = await ProxyByDialog.show(
                              context,
                              store,
                              initialName: detail.proxyBy,
                            );
                            if (entered == null) return;
                            proxyBy = entered;
                          }
                          await store.markLectureAttendance(
                            lec.id,
                            s,
                            proxyBy: proxyBy,
                          );
                        },
                      );
                    }).toList(),
                  ),
                  if (store.superModeEnabled &&
                      detail.status == AttendanceStatus.proxy) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          Icons.how_to_reg_rounded,
                          size: 18,
                          color: sb.proxyColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            detail.proxyBy.isNotEmpty
                                ? 'Proxy by ${detail.proxyBy}'
                                : 'Proxy person not specified',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: sb.proxyColor,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final entered = await ProxyByDialog.show(
                              context,
                              store,
                              initialName: detail.proxyBy,
                              title: 'Edit proxy person',
                            );
                            if (entered == null) return;
                            await store.markLectureAttendance(
                              lec.id,
                              AttendanceStatus.proxy,
                              proxyBy: entered,
                            );
                          },
                          child: const Text('Edit'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
