import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/enums.dart';
import '../models/models.dart';
import '../utils/time_utils.dart';
import 'attendance_engine.dart';

class PdfNoteItem {
  final LectureNote note;
  final Lecture? lecture;
  final Subject? subject;
  final Faculty? faculty;

  const PdfNoteItem({
    required this.note,
    this.lecture,
    this.subject,
    this.faculty,
  });
}

class PdfExportService {
  static Future<Uint8List> generateLectureNotesPdf({
    required String documentTitle,
    required String subtitle,
    required List<PdfNoteItem> items,
  }) async {
    final doc = pw.Document(
      title: documentTitle,
      author: 'SafeBunk',
    );
    final generatedDate = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.teal700, width: 1.5),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    documentTitle,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.teal900,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    pw.Text(
                      subtitle,
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                ],
              ),
              pw.Text(
                'SafeBunk Notes',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.teal700,
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.grey300, width: 0.7),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Exported $generatedDate',
                style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
              ),
            ],
          ),
        ),
        build: (context) {
          if (items.isEmpty) {
            return [
              pw.Center(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.all(40),
                  child: pw.Text('No notes selected for export.'),
                ),
              ),
            ];
          }

          final widgets = <pw.Widget>[];
          for (int idx = 0; idx < items.length; idx++) {
            final item = items[idx];
            final subjName = item.subject?.name ??
                item.lecture?.subjectNameSnapshot ??
                'Subject';
            final facName = item.faculty?.name ??
                item.lecture?.facultyNameSnapshot ??
                'Faculty';
            final dateText = item.lecture != null
                ? TimeUtils.formatDisplayDate(item.lecture!.date)
                : DateFormat('dd MMM yyyy').format(item.note.updatedAt);
            final lecNum = item.lecture?.lectureNumber ?? 1;
            final timeRange = item.lecture != null
                ? '${TimeUtils.formatMinutes(item.lecture!.startTimeMinutes)} - ${TimeUtils.formatMinutes(item.lecture!.endTimeMinutes)}'
                : '';

            widgets.add(
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 14, bottom: 8),
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.teal50,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: PdfColors.teal200),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            item.note.title.isNotEmpty
                                ? item.note.title
                                : 'Lecture #$lecNum Notes',
                            style: pw.TextStyle(
                              fontSize: 13.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.teal900,
                            ),
                          ),
                        ),
                        if (item.note.isImportant)
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.amber200,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              'IMPORTANT',
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.amber900,
                              ),
                            ),
                          ),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Subject: $subjName  |  Faculty: $facName',
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey800,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Lecture #$lecNum  |  $dateText${timeRange.isNotEmpty ? ' ($timeRange)' : ''}',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
            );

            int numberedCounter = 0;
            for (final block in item.note.blocks) {
              if (block.text.trim().isEmpty) continue;
              if (block.type != NoteBlockType.numbered) {
                numberedCounter = 0;
              }
              switch (block.type) {
                case NoteBlockType.heading1:
                  widgets.add(
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 8, bottom: 4),
                      child: pw.Text(
                        block.text,
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey900,
                        ),
                      ),
                    ),
                  );
                case NoteBlockType.heading2:
                  widgets.add(
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
                      child: pw.Text(
                        block.text,
                        style: pw.TextStyle(
                          fontSize: 11.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.teal800,
                        ),
                      ),
                    ),
                  );
                case NoteBlockType.bullet:
                  widgets.add(
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 12, bottom: 3),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('-  ',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 10.5)),
                          pw.Expanded(
                            child: _renderTextMaybeHighlighted(block),
                          ),
                        ],
                      ),
                    ),
                  );
                case NoteBlockType.numbered:
                  numberedCounter++;
                  widgets.add(
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 12, bottom: 3),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('$numberedCounter. ',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 10.5)),
                          pw.Expanded(
                            child: _renderTextMaybeHighlighted(block),
                          ),
                        ],
                      ),
                    ),
                  );
                case NoteBlockType.highlight:
                  widgets.add(
                    pw.Container(
                      margin: const pw.EdgeInsets.symmetric(vertical: 4),
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.amber50,
                        border: const pw.Border(
                          left: pw.BorderSide(color: PdfColors.amber600, width: 3),
                        ),
                      ),
                      child: pw.Text(
                        block.text,
                        style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 2),
                      ),
                    ),
                  );
                case NoteBlockType.paragraph:
                  widgets.add(
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 4),
                      child: _renderTextMaybeHighlighted(block),
                    ),
                  );
              }
            }

            if (item.note.attachments.isNotEmpty) {
              widgets.add(
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 6),
                  child: pw.Text(
                    'Attachments: ${item.note.attachments.map((a) => a.name).join(', ')}',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
              );
            }

            if (idx < items.length - 1) {
              widgets.add(pw.Divider(color: PdfColors.grey300, height: 18));
            }
          }
          return widgets;
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _renderTextMaybeHighlighted(NoteBlock block) {
    return pw.Container(
      padding: block.isHighlighted
          ? const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2)
          : pw.EdgeInsets.zero,
      color: block.isHighlighted ? PdfColors.yellow100 : null,
      child: pw.Text(
        block.text,
        style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 2),
      ),
    );
  }

  static Future<Uint8List> generateAttendanceReportPdf({
    required Semester semester,
    required AttendanceStats overallStats,
    required List<SubjectAttendanceSummary> summaries,
    required StreakResult streaks,
  }) async {
    final doc = pw.Document(
      title: 'SafeBunk Attendance Report - ${semester.name}',
      author: 'SafeBunk',
    );
    final generatedDate = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Generated by SafeBunk | $generatedDate',
                style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600)),
            pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
          ],
        ),
        build: (context) => [
          pw.Text(
            'SafeBunk Attendance Report',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.teal900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '${semester.name}  (${TimeUtils.formatDisplayDate(semester.startDate)} - ${TimeUtils.formatDisplayDate(semester.endDate)})',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.teal50,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColors.teal200),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _metricCell('Overall', '${overallStats.percentage.toStringAsFixed(1)}%'),
                _metricCell('Attended', '${overallStats.attended} / ${overallStats.conducted}'),
                _metricCell('Missed', '${overallStats.missed}'),
                _metricCell('Cancelled', '${overallStats.cancelled}'),
                _metricCell('Best Streak', '${streaks.longestStreak}'),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Subject-wise Breakdown',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            headers: [
              'Subject',
              'Attended',
              'Conducted',
              'Percentage',
              'Target',
              'Status',
            ],
            data: summaries.map((s) {
              final st = s.overallStats;
              return [
                s.subject.name,
                '${st.attended}',
                '${st.conducted}',
                '${st.percentage.toStringAsFixed(1)}%',
                '${st.targetPercentage.toStringAsFixed(0)}%',
                st.conducted == 0
                    ? 'No classes'
                    : (st.isEligible ? 'Eligible' : 'Need ${st.lecturesRequired}'),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 18),
          for (final s in summaries)
            if (s.theoryBreakdowns.isNotEmpty || s.labBreakdowns.isNotEmpty) ...[
              pw.Text(
                '${s.subject.name} - Faculty & Lab Breakdown',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.teal800,
                ),
              ),
              pw.SizedBox(height: 4),
              ...s.theoryBreakdowns.map(
                (tb) => pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 10, bottom: 2),
                  child: pw.Text(
                    '- Theory | ${tb.displayName}: ${tb.stats.attended}/${tb.stats.conducted} (${tb.stats.percentage.toStringAsFixed(1)}%) - ${tb.stats.summaryMessage}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ),
              ...s.labBreakdowns.map(
                (lb) => pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 10, bottom: 2),
                  child: pw.Text(
                    '- Lab | ${lb.displayName}: ${lb.stats.attended}/${lb.stats.conducted} (${lb.stats.percentage.toStringAsFixed(1)}%) - ${lb.stats.summaryMessage}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ),
              pw.SizedBox(height: 8),
            ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _metricCell(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal900,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
      ],
    );
  }
}
