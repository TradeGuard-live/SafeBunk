import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../services/attendance_engine.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/proxy_by_dialog.dart';
import '../widgets/status_pill.dart';
import 'lecture_detail_screen.dart';

class FacultyHistoryScreen extends StatelessWidget {
  final String subjectId;
  final String subjectFacultyId;

  const FacultyHistoryScreen({
    super.key,
    required this.subjectId,
    required this.subjectFacultyId,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    final subject = store.subjectMap[subjectId];
    final sf = store.subjectFacultyMap[subjectFacultyId];
    final faculty = sf != null ? store.facultyMap[sf.facultyId] : null;

    final lectures = store.allLectureDetails
        .where((l) =>
            l.lecture.subjectId == subjectId &&
            l.lecture.subjectFacultyId == subjectFacultyId)
        .toList()
      ..sort((a, b) {
        final dateCmp = b.lecture.date.compareTo(a.lecture.date);
        if (dateCmp != 0) return dateCmp;
        return b.lecture.startTimeMinutes
            .compareTo(a.lecture.startTimeMinutes);
      });

    final target = sf?.targetPercentage ??
        subject?.targetPercentage ??
        store.appSettings.defaultTargetPercentage;
    final stats = AttendanceEngine.statsFromLectures(
      lectures,
      targetPercentage: target,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(faculty?.name ?? 'Faculty History'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: sb.accentSoftColor,
                        child: Text(
                          faculty?.shortCode.isNotEmpty == true
                              ? faculty!.shortCode
                              : 'F',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              faculty?.name ?? 'Faculty',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${subject?.name ?? ''} • ${sf?.role.label ?? ''}'
                              '${sf?.labName.isNotEmpty == true ? ' (${sf!.labName})' : ''}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: sb.mutedTextColor,
                              ),
                            ),
                            if (sf?.roomNumber.isNotEmpty == true ||
                                faculty?.department.isNotEmpty == true)
                              Text(
                                '${sf?.roomNumber ?? ''}${sf?.roomNumber.isNotEmpty == true && faculty?.department.isNotEmpty == true ? ' • ' : ''}${faculty?.department ?? ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sb.mutedTextColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        stats.conducted == 0
                            ? '—%'
                            : '${stats.percentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: sb.colorForHealth(stats.healthStatus),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Metric('Conducted', '${stats.conducted}'),
                      _Metric('Attended', '${stats.attended}'),
                      if (store.superModeEnabled)
                        _Metric('Proxy', '${stats.proxy}'),
                      _Metric('Missed', '${stats.missed}'),
                      _Metric('Cancelled', '${stats.cancelled}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: sb.bgForHealth(stats.healthStatus),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      stats.summaryMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: sb.colorForHealth(stats.healthStatus),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Chronological Lecture History (${lectures.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (lectures.isEmpty)
            EmptyStateView(
              icon: Icons.history_rounded,
              title: 'No lectures logged yet',
              subtitle:
                  'Lectures attended, missed, or cancelled with this faculty will appear here chronologically.',
            )
          else
            ...lectures.map((item) {
              final lec = item.lecture;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LectureDetailScreen(lectureId: lec.id),
                        ),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: sb.accentSoftColor,
                      child: Text(
                        '#${lec.lectureNumber}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: cs.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      TimeUtils.formatDisplayDate(lec.date),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${TimeUtils.formatTimeRange(lec.startTimeMinutes, lec.endTimeMinutes)}'
                          '${lec.roomNumber.isNotEmpty ? ' • ${lec.roomNumber}' : ''}',
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusBadge.fromAttendanceStatus(
                              context,
                              item.status,
                              superMode: store.superModeEnabled,
                            ),
                            if (store.superModeEnabled &&
                                item.status == AttendanceStatus.proxy &&
                                item.proxyBy.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'by ${item.proxyBy}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: sb.proxyColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton<AttendanceStatus>(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onSelected: (status) async {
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
                      itemBuilder: (_) => AttendanceStatus.visibleStatuses(
                        superMode: store.superModeEnabled,
                      )
                          .map((s) => PopupMenuItem(
                                value: s,
                                child: Text('Mark ${s.label}'),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: sb.mutedTextColor),
        ),
      ],
    );
  }
}
