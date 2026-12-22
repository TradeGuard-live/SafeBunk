import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../providers/safebunk_store.dart';
import '../services/attendance_engine.dart';
import '../theme/safebunk_theme.dart';
import '../widgets/faculty_crud_dialogs.dart';
import '../widgets/proxy_by_dialog.dart';
import '../widgets/status_pill.dart';
import '../widgets/what_if_simulator_sheet.dart';
import 'faculty_history_screen.dart';
import 'subjects_screen.dart';

class SubjectDetailScreen extends StatelessWidget {
  final String subjectId;

  const SubjectDetailScreen({super.key, required this.subjectId});

  Future<void> _confirmArchiveOrDelete(
    BuildContext context,
    SafeBunkStore store,
    Subject subject,
  ) async {
    final hasLectures = store.lectures.any((l) => l.subjectId == subject.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(hasLectures ? 'Archive ${subject.name}?' : 'Delete ${subject.name}?'),
        content: Text(
          hasLectures
              ? 'This subject has conducted lecture history. SafeBunk will archive it so attendance records remain preserved.'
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
      await store.deleteOrArchiveSubject(subject.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;
    final summary = store.summaryForSubject(subjectId);

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Subject')),
        body: const Center(child: Text('Subject not found.')),
      );
    }

    final subject = summary.subject;
    final stats = summary.overallStats;
    final subjColor = Color(subject.colorValue);
    final theoryMode = store.appSettings.theoryMode;
    final labMode = store.appSettings.labMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(subject.name),
        actions: [
          IconButton(
            tooltip: 'What-If Simulator',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => WhatIfSimulatorSheet.show(
              context,
              title: subject.name,
              baseline: stats,
            ),
          ),
          IconButton(
            tooltip: 'Edit Subject',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => SubjectFormDialog.show(context, existing: subject),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'proxy':
                  QuickMarkSubjectHelper.markWithFacultyPicker(
                    context,
                    store,
                    subject,
                    AttendanceStatus.proxy,
                  );
                case 'cancelled':
                  QuickMarkSubjectHelper.markWithFacultyPicker(
                    context,
                    store,
                    subject,
                    AttendanceStatus.cancelled,
                  );
                case 'delete':
                  _confirmArchiveOrDelete(context, store, subject);
              }
            },
            itemBuilder: (_) => [
              if (store.superModeEnabled)
                const PopupMenuItem(
                  value: 'proxy',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.how_to_reg_rounded),
                    title: Text('Log Proxy Class'),
                  ),
                ),
              const PopupMenuItem(
                value: 'cancelled',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.block_rounded),
                  title: Text('Log Cancelled Class'),
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.archive_outlined),
                  title: Text('Archive / Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_subject_detail',
        onPressed: () => MapFacultySubjectDialog.show(
          context,
          initialSubject: subject,
        ),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Map Faculty / Lab'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Overall Subject Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: sb.cardBorderColor),
            ),
            child: Row(
              children: [
                AttendanceRingGauge(
                  percentage: stats.percentage,
                  size: 86,
                  strokeWidth: 8,
                  progressColor: sb.colorForHealth(stats.healthStatus),
                  trackColor: sb.bgForHealth(stats.healthStatus),
                  textColor: cs.onSurface,
                  subtitle: 'Overall',
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: subjColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            subject.shortName.isNotEmpty
                                ? subject.shortName
                                : subject.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        store.superModeEnabled
                            ? '${stats.attended} attended (${stats.proxy} proxy) • ${stats.missed} missed • ${stats.cancelled} cancelled'
                            : '${stats.attended} attended • ${stats.missed} missed • ${stats.cancelled} cancelled',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: sb.mutedTextColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stats.summaryMessage,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: sb.colorForHealth(stats.healthStatus),
                          fontSize: 13,
                        ),
                      ),
                      if (subject.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subject.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: sb.mutedTextColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Theory Attendance Section
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theory Attendance',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      theoryMode.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: sb.mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => MapFacultySubjectDialog.show(
                  context,
                  initialSubject: subject,
                  initialRole: LectureType.theory,
                ),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add Lecture'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (summary.combinedTheoryStats != null)
            _CombinedStatsCard(
              title:
                  'Combined Theory (${subject.shortName.isNotEmpty ? subject.shortName : subject.name})',
              stats: summary.combinedTheoryStats!,
              icon: Icons.layers_rounded,
              superMode: store.superModeEnabled,
            ),

          if (summary.theoryBreakdowns.isEmpty &&
              summary.combinedTheoryStats == null)
            _EmptyRoleCard(
              text: 'No theory faculties mapped yet.',
              onAdd: () => MapFacultySubjectDialog.show(
                context,
                initialSubject: subject,
                initialRole: LectureType.theory,
              ),
            )
          else
            ...summary.theoryBreakdowns.map(
              (tb) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _FacultyBreakdownCard(
                  breakdown: tb,
                  superMode: store.superModeEnabled,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FacultyHistoryScreen(
                          subjectId: subject.id,
                          subjectFacultyId: tb.subjectFaculty.id,
                        ),
                      ),
                    );
                  },
                  onMarkPresent: () => store.quickMarkSubject(
                    subject.id,
                    AttendanceStatus.present,
                    subjectFacultyId: tb.subjectFaculty.id,
                  ),
                  onMarkProxy: store.superModeEnabled
                      ? () async {
                          final proxyBy = await ProxyByDialog.show(
                            context,
                            store,
                          );
                          if (proxyBy == null) return;
                          await store.quickMarkSubject(
                            subject.id,
                            AttendanceStatus.proxy,
                            subjectFacultyId: tb.subjectFaculty.id,
                            proxyBy: proxyBy,
                          );
                        }
                      : null,
                  onMarkAbsent: () => store.quickMarkSubject(
                    subject.id,
                    AttendanceStatus.absent,
                    subjectFacultyId: tb.subjectFaculty.id,
                  ),
                  onEditMapping: () => MapFacultySubjectDialog.show(
                    context,
                    existingMapping: tb.subjectFaculty,
                  ),
                  onRemove: () =>
                      store.removeSubjectFaculty(tb.subjectFaculty.id),
                ),
              ),
            ),

          const SizedBox(height: 20),

          // Lab Attendance Section
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lab Attendance',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      labMode.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: sb.mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => MapFacultySubjectDialog.show(
                  context,
                  initialSubject: subject,
                  initialRole: LectureType.lab,
                ),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add Lab'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (summary.combinedLabStats != null)
            _CombinedStatsCard(
              title:
                  'Combined Labs (${subject.shortName.isNotEmpty ? subject.shortName : subject.name})',
              stats: summary.combinedLabStats!,
              icon: Icons.science_rounded,
              superMode: store.superModeEnabled,
            ),

          if (summary.labBreakdowns.isEmpty && summary.combinedLabStats == null)
            _EmptyRoleCard(
              text: 'No labs or lab faculties mapped yet.',
              onAdd: () => MapFacultySubjectDialog.show(
                context,
                initialSubject: subject,
                initialRole: LectureType.lab,
              ),
            )
          else
            ...summary.labBreakdowns.map(
              (lb) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _FacultyBreakdownCard(
                  breakdown: lb,
                  superMode: store.superModeEnabled,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FacultyHistoryScreen(
                          subjectId: subject.id,
                          subjectFacultyId: lb.subjectFaculty.id,
                        ),
                      ),
                    );
                  },
                  onMarkPresent: () => store.quickMarkSubject(
                    subject.id,
                    AttendanceStatus.present,
                    subjectFacultyId: lb.subjectFaculty.id,
                  ),
                  onMarkProxy: store.superModeEnabled
                      ? () async {
                          final proxyBy = await ProxyByDialog.show(
                            context,
                            store,
                          );
                          if (proxyBy == null) return;
                          await store.quickMarkSubject(
                            subject.id,
                            AttendanceStatus.proxy,
                            subjectFacultyId: lb.subjectFaculty.id,
                            proxyBy: proxyBy,
                          );
                        }
                      : null,
                  onMarkAbsent: () => store.quickMarkSubject(
                    subject.id,
                    AttendanceStatus.absent,
                    subjectFacultyId: lb.subjectFaculty.id,
                  ),
                  onEditMapping: () => MapFacultySubjectDialog.show(
                    context,
                    existingMapping: lb.subjectFaculty,
                  ),
                  onRemove: () =>
                      store.removeSubjectFaculty(lb.subjectFaculty.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CombinedStatsCard extends StatelessWidget {
  final String title;
  final AttendanceStats stats;
  final IconData icon;
  final bool superMode;

  const _CombinedStatsCard({
    required this.title,
    required this.stats,
    required this.icon,
    this.superMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final color = sb.colorForHealth(stats.healthStatus);
    final bg = sb.bgForHealth(stats.healthStatus);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: bg,
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    superMode && stats.proxy > 0
                        ? '${stats.attended}/${stats.conducted} (${stats.proxy} proxy) • ${stats.summaryMessage}'
                        : '${stats.attended}/${stats.conducted} conducted • ${stats.summaryMessage}',
                    style: TextStyle(fontSize: 12, color: sb.mutedTextColor),
                  ),
                ],
              ),
            ),
            Text(
              stats.conducted == 0
                  ? '—%'
                  : '${stats.percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRoleCard extends StatelessWidget {
  final String text;
  final VoidCallback onAdd;

  const _EmptyRoleCard({required this.text, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    return Card(
      child: ListTile(
        title: Text(text, style: TextStyle(color: sb.mutedTextColor)),
        trailing: TextButton(onPressed: onAdd, child: const Text('Map')),
      ),
    );
  }
}

class _FacultyBreakdownCard extends StatelessWidget {
  final FacultyAttendanceBreakdown breakdown;
  final bool superMode;
  final VoidCallback onTap;
  final VoidCallback onMarkPresent;
  final VoidCallback? onMarkProxy;
  final VoidCallback onMarkAbsent;
  final VoidCallback onEditMapping;
  final VoidCallback onRemove;

  const _FacultyBreakdownCard({
    required this.breakdown,
    this.superMode = false,
    required this.onTap,
    required this.onMarkPresent,
    this.onMarkProxy,
    required this.onMarkAbsent,
    required this.onEditMapping,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final stats = breakdown.stats;
    final color = sb.colorForHealth(stats.healthStatus);
    final bg = sb.bgForHealth(stats.healthStatus);
    final sf = breakdown.subjectFaculty;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: bg,
                    child: Text(
                      breakdown.faculty?.shortCode.isNotEmpty == true
                          ? breakdown.faculty!.shortCode
                          : 'F',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          breakdown.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          superMode && stats.proxy > 0
                              ? '${sf.role.label}${sf.roomNumber.isNotEmpty ? ' • ${sf.roomNumber}' : ''} • ${stats.attended}/${stats.conducted} (${stats.proxy} proxy)'
                              : '${sf.role.label}${sf.roomNumber.isNotEmpty ? ' • ${sf.roomNumber}' : ''} • ${stats.attended}/${stats.conducted} lectures',
                          style: TextStyle(
                            fontSize: 12,
                            color: sb.mutedTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      stats.conducted == 0
                          ? '—%'
                          : '${stats.percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit mapping',
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: sb.mutedTextColor,
                    ),
                    onPressed: onEditMapping,
                  ),
                  IconButton(
                    tooltip: 'Unmap faculty',
                    icon: Icon(
                      Icons.link_off_rounded,
                      size: 18,
                      color: sb.mutedTextColor,
                    ),
                    onPressed: onRemove,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                stats.summaryMessage,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onTap,
                      icon: const Icon(Icons.history_rounded, size: 17),
                      label: const Text('Lecture History'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: onMarkPresent,
                    style: IconButton.styleFrom(
                      backgroundColor: sb.safeBgColor,
                      foregroundColor: sb.safeColor,
                    ),
                    icon: const Icon(Icons.check_rounded),
                  ),
                  if (superMode && onMarkProxy != null) ...[
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      tooltip: 'Mark Proxy',
                      onPressed: onMarkProxy,
                      style: IconButton.styleFrom(
                        backgroundColor: sb.proxyBgColor,
                        foregroundColor: sb.proxyColor,
                      ),
                      icon: const Icon(Icons.how_to_reg_rounded),
                    ),
                  ],
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    onPressed: onMarkAbsent,
                    style: IconButton.styleFrom(
                      backgroundColor: sb.belowBgColor,
                      foregroundColor: sb.belowColor,
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
