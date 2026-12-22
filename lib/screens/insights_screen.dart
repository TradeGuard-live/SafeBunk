import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/safebunk_store.dart';
import '../services/pdf_export_service.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/proxy_by_dialog.dart';
import '../widgets/status_pill.dart';
import '../widgets/what_if_simulator_sheet.dart';
import 'attendance_calendar_screen.dart';
import 'pdf_preview_screen.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    final overall = store.overallStats;
    final streaks = store.streaks;
    final summaries = store.subjectSummaries;
    final heatmap = store.calendarHeatmap;
    final semester = store.activeSemester;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Insights'),
        actions: [
          IconButton(
            tooltip: 'Export Semester Attendance PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: semester == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PdfPreviewScreen(
                          title: '${semester.name} Attendance Report',
                          fileName: 'safebunk_attendance_report.pdf',
                          buildPdf: () =>
                              PdfExportService.generateAttendanceReportPdf(
                            semester: semester,
                            overallStats: overall,
                            summaries: summaries,
                            streaks: streaks,
                            includeProxy: store.superModeEnabled,
                            proxyByPerson: store.superModeEnabled
                                ? store.proxyHelperSummaries
                                    .map((p) => MapEntry(p.name, p.count))
                                    .toList()
                                : const [],
                          ),
                        ),
                      ),
                    );
                  },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Overall KPI Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AttendanceRingGauge(
                        percentage: overall.percentage,
                        size: 86,
                        strokeWidth: 8,
                        progressColor: sb.colorForHealth(overall.healthStatus),
                        trackColor: sb.bgForHealth(overall.healthStatus),
                        textColor: cs.onSurface,
                        subtitle:
                            'Target ${overall.targetPercentage.toStringAsFixed(0)}%',
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              semester?.name ?? 'Current Semester',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              overall.conducted == 0
                                  ? 'No conducted lectures yet'
                                  : overall.isEligible
                                      ? 'Eligible • Meeting target'
                                      : 'Below target • Recovery needed',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: sb.colorForHealth(overall.healthStatus),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              overall.summaryMessage,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: sb.mutedTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _KpiBox(
                        label: 'Attended',
                        value: '${overall.attended}',
                        color: sb.safeColor,
                        bg: sb.safeBgColor,
                      ),
                      if (store.superModeEnabled) ...[
                        const SizedBox(width: 8),
                        _KpiBox(
                          label: 'Proxy',
                          value: '${overall.proxy}',
                          color: sb.proxyColor,
                          bg: sb.proxyBgColor,
                        ),
                      ],
                      const SizedBox(width: 8),
                      _KpiBox(
                        label: 'Missed',
                        value: '${overall.missed}',
                        color: sb.belowColor,
                        bg: sb.belowBgColor,
                      ),
                      const SizedBox(width: 8),
                      _KpiBox(
                        label: 'Streak',
                        value: '${streaks.currentStreak}',
                        color: cs.primary,
                        bg: sb.accentSoftColor,
                      ),
                      const SizedBox(width: 8),
                      _KpiBox(
                        label: 'Best',
                        value: '${streaks.longestStreak}',
                        color: sb.neutralColor,
                        bg: sb.neutralBgColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Simulator + Report Quick Row
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => WhatIfSimulatorSheet.show(
                    context,
                    title: semester?.name ?? 'Overall Semester',
                    baseline: overall,
                  ),
                  icon: const Icon(Icons.auto_graph_rounded),
                  label: const Text('What-If Simulator'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AttendanceCalendarScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('Calendar'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Attendance Heatmap (Last 28 Days)
          Text(
            '28-Day Attendance Heatmap',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 28,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                    ),
                    itemBuilder: (_, idx) {
                      final dt = DateTime.now()
                          .subtract(Duration(days: 27 - idx));
                      final key = TimeUtils.formatDateKey(dt);
                      final daySum = heatmap[key];
                      Color cellColor =
                          cs.surfaceContainerHighest.withValues(alpha: 0.45);
                      if (daySum != null) {
                        if (daySum.conducted > 0) {
                          if (store.superModeEnabled &&
                              daySum.proxy > 0 &&
                              daySum.absent == 0) {
                            cellColor = sb.proxyColor;
                          } else if (daySum.ratio >= 0.99) {
                            cellColor = sb.safeColor;
                          } else if (daySum.ratio >= 0.5) {
                            cellColor = sb.approachingColor;
                          } else {
                            cellColor = sb.belowColor;
                          }
                        } else if (daySum.cancelled > 0) {
                          cellColor = sb.neutralColor;
                        }
                      }
                      return Tooltip(
                        message: daySum == null
                            ? '${TimeUtils.formatShortDate(key)}: No classes'
                            : (store.superModeEnabled && daySum.proxy > 0
                                ? '${TimeUtils.formatShortDate(key)}: ${daySum.present}P (${daySum.proxy} Pr) / ${daySum.absent}A'
                                : '${TimeUtils.formatShortDate(key)}: ${daySum.present}P / ${daySum.absent}A'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: cellColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${dt.day}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: daySum != null && daySum.conducted > 0
                                    ? Colors.white
                                    : sb.mutedTextColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          if (store.superModeEnabled) ...[
            Text(
              'Proxies By Person',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (store.proxyHelperSummaries.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No proxy lectures recorded yet.',
                    style: TextStyle(color: sb.mutedTextColor),
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (int i = 0; i < store.proxyHelperSummaries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Builder(
                        builder: (_) {
                          final helper = store.proxyHelperSummaries[i];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: sb.proxyBgColor,
                              child: Icon(
                                Icons.how_to_reg_rounded,
                                color: sb.proxyColor,
                                size: 19,
                              ),
                            ),
                            title: Text(
                              helper.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              'Tap to view ${helper.count} covered lecture${helper.count == 1 ? '' : 's'}',
                              style: TextStyle(
                                fontSize: 12,
                                color: sb.mutedTextColor,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: sb.proxyBgColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${helper.count}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: sb.proxyColor,
                                ),
                              ),
                            ),
                            onTap: () => ProxyByDialog.showHelperLecturesSheet(
                              context,
                              helper,
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 20),
          ],

          Text(
            'Subject, Faculty & Lab Breakdown',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          if (summaries.isEmpty)
            EmptyStateView(
              icon: Icons.insights_rounded,
              title: 'No analytics data yet',
              subtitle:
                  'Add subjects and mark lecture attendance to unlock subject-wise, faculty-wise, and lab-wise insights.',
            )
          else
            ...summaries.map((summary) {
              final st = summary.overallStats;
              final color = sb.colorForHealth(st.healthStatus);
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(summary.subject.colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              summary.subject.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          Text(
                            st.conducted == 0
                                ? '—%'
                                : '${st.percentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: st.conducted == 0
                              ? 0
                              : (st.percentage / 100.0).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: cs.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        store.superModeEnabled && st.proxy > 0
                            ? '${st.attended}/${st.conducted} (${st.proxy} proxy) • Target ${st.targetPercentage.toStringAsFixed(0)}% • ${st.summaryMessage}'
                            : '${st.attended}/${st.conducted} • Target ${st.targetPercentage.toStringAsFixed(0)}% • ${st.summaryMessage}',
                        style: TextStyle(
                          fontSize: 12,
                          color: sb.mutedTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (summary.theoryBreakdowns.isNotEmpty) ...[
                        const Divider(height: 16),
                        Text(
                          'Theory Faculties',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: sb.mutedTextColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...summary.theoryBreakdowns.map(
                          (tb) => _MiniBreakdownRow(
                            name: tb.displayName,
                            stats: tb.stats,
                            superMode: store.superModeEnabled,
                          ),
                        ),
                      ],
                      if (summary.labBreakdowns.isNotEmpty) ...[
                        const Divider(height: 16),
                        Text(
                          'Labs',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: sb.mutedTextColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...summary.labBreakdowns.map(
                          (lb) => _MiniBreakdownRow(
                            name: lb.displayName,
                            stats: lb.stats,
                            superMode: store.superModeEnabled,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _KpiBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;

  const _KpiBox({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBreakdownRow extends StatelessWidget {
  final String name;
  final dynamic stats;
  final bool superMode;

  const _MiniBreakdownRow({
    required this.name,
    required this.stats,
    this.superMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final col = sb.colorForHealth(stats.healthStatus);
    final proxySuffix = superMode && (stats.proxy as int) > 0
        ? ' • ${stats.proxy} Pr'
        : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '${stats.attended}/${stats.conducted} (${stats.conducted == 0 ? '—' : '${stats.percentage.toStringAsFixed(0)}%'}$proxySuffix)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: col,
            ),
          ),
        ],
      ),
    );
  }
}
