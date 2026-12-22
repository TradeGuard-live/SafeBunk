import 'dart:math' as math;

import '../data/safebunk_repository.dart';
import '../models/enums.dart';
import '../models/models.dart';

class AttendanceStats {
  final int attended;
  final int proxy;
  final int missed;
  final int cancelled;
  final int pending;
  final int conducted;
  final double percentage;
  final double targetPercentage;
  final int lecturesRequired;
  final int maxSafeBunks;
  final bool isTargetImpossible;
  final bool isEligible;
  final AttendanceHealthStatus healthStatus;
  final String summaryMessage;

  const AttendanceStats({
    required this.attended,
    this.proxy = 0,
    required this.missed,
    required this.cancelled,
    required this.pending,
    required this.conducted,
    required this.percentage,
    required this.targetPercentage,
    required this.lecturesRequired,
    required this.maxSafeBunks,
    required this.isTargetImpossible,
    required this.isEligible,
    required this.healthStatus,
    required this.summaryMessage,
  });

  factory AttendanceStats.empty({double targetPercentage = 75.0}) {
    return calculate(
      attended: 0,
      missed: 0,
      cancelled: 0,
      pending: 0,
      proxy: 0,
      targetPercentage: targetPercentage,
    );
  }

  /// Core exact formula engine:
  /// - Cancelled and pending lectures are NEVER counted as conducted.
  /// - Proxy lectures count as attended lectures (and are tracked separately
  ///   in [proxy] for Super Mode only).
  /// - Current percentage = (Attended / Conducted) * 100.
  /// - Minimum consecutive lectures required to reach target P (0..1):
  ///   N = CEILING((P * Conducted - Attended) / (1 - P)).
  static AttendanceStats calculate({
    required int attended,
    required int missed,
    int cancelled = 0,
    int pending = 0,
    int proxy = 0,
    double targetPercentage = 75.0,
  }) {
    final safeAttended = math.max(0, attended);
    final safeProxy = math.max(0, proxy);
    final safeMissed = math.max(0, missed);
    final safeCancelled = math.max(0, cancelled);
    final safePending = math.max(0, pending);
    final conducted = safeAttended + safeMissed;
    final clampedTarget = targetPercentage.clamp(0.0, 100.0);
    final p = clampedTarget / 100.0;

    if (conducted == 0) {
      return AttendanceStats(
        attended: 0,
        proxy: safeProxy,
        missed: 0,
        cancelled: safeCancelled,
        pending: safePending,
        conducted: 0,
        percentage: 0.0,
        targetPercentage: clampedTarget,
        lecturesRequired: p > 0 ? 1 : 0,
        maxSafeBunks: 0,
        isTargetImpossible: false,
        isEligible: clampedTarget == 0.0,
        healthStatus: AttendanceHealthStatus.neutral,
        summaryMessage: 'No lectures conducted yet',
      );
    }

    final pct = (safeAttended / conducted) * 100.0;
    const epsilon = 1e-9;
    final isEligible = pct + 1e-6 >= clampedTarget;

    int requiredLectures = 0;
    int safeBunks = 0;
    bool impossible = false;

    if (p >= 1.0 - epsilon) {
      // 100% target edge case
      if (safeMissed > 0) {
        impossible = true;
        requiredLectures = -1;
        safeBunks = 0;
      } else {
        requiredLectures = 0;
        safeBunks = 0;
      }
    } else if (p <= epsilon) {
      // 0% target edge case
      requiredLectures = 0;
      safeBunks = 999;
    } else if (!isEligible) {
      final raw = (p * conducted - safeAttended) / (1.0 - p);
      requiredLectures = math.max(1, (raw - epsilon).ceil());
      safeBunks = 0;
    } else {
      // Safe bunks: maximum additional missed lectures B such that
      // Attended / (Conducted + B) >= P  =>  B <= (Attended - P * Conducted) / P
      final rawBunks = (safeAttended - p * conducted) / p;
      safeBunks = math.max(0, (rawBunks + epsilon).floor());
      requiredLectures = 0;
    }

    final AttendanceHealthStatus health;
    if (impossible || !isEligible) {
      if (pct >= clampedTarget - 5.0 && !impossible) {
        health = AttendanceHealthStatus.below;
      } else {
        health = AttendanceHealthStatus.below;
      }
    } else if (safeBunks <= 1 && pct < clampedTarget + 5.0) {
      health = AttendanceHealthStatus.approaching;
    } else {
      health = AttendanceHealthStatus.safe;
    }

    final String message;
    if (impossible) {
      message = '100% target cannot be reached after a missed lecture';
    } else if (!isEligible) {
      message =
          'Attend next $requiredLectures lecture${requiredLectures == 1 ? '' : 's'} in a row to reach ${clampedTarget.toStringAsFixed(0)}%';
    } else if (safeBunks == 0) {
      message = 'On the edge! Do not miss the next lecture';
    } else if (p <= epsilon) {
      message = 'Target is 0% — no mandatory lectures';
    } else {
      message =
          'Safe to bunk $safeBunks lecture${safeBunks == 1 ? '' : 's'}';
    }

    return AttendanceStats(
      attended: safeAttended,
      proxy: safeProxy,
      missed: safeMissed,
      cancelled: safeCancelled,
      pending: safePending,
      conducted: conducted,
      percentage: pct,
      targetPercentage: clampedTarget,
      lecturesRequired: requiredLectures,
      maxSafeBunks: safeBunks,
      isTargetImpossible: impossible,
      isEligible: isEligible,
      healthStatus: health,
      summaryMessage: message,
    );
  }
}

class FacultyAttendanceBreakdown {
  final SubjectFaculty subjectFaculty;
  final Faculty? faculty;
  final AttendanceStats stats;

  const FacultyAttendanceBreakdown({
    required this.subjectFaculty,
    required this.faculty,
    required this.stats,
  });

  String get displayName {
    if (subjectFaculty.role == LectureType.lab &&
        subjectFaculty.labName.trim().isNotEmpty) {
      final facName = faculty?.shortCode.isNotEmpty == true
          ? faculty!.shortCode
          : (faculty?.name ?? '');
      return facName.isNotEmpty
          ? '${subjectFaculty.labName} ($facName)'
          : subjectFaculty.labName;
    }
    return faculty?.name ?? 'Assigned Faculty';
  }
}

class SubjectAttendanceSummary {
  final Subject subject;
  final AttendanceStats overallStats;
  final AttendanceStats? combinedTheoryStats;
  final AttendanceStats? combinedLabStats;
  final List<FacultyAttendanceBreakdown> theoryBreakdowns;
  final List<FacultyAttendanceBreakdown> labBreakdowns;

  const SubjectAttendanceSummary({
    required this.subject,
    required this.overallStats,
    this.combinedTheoryStats,
    this.combinedLabStats,
    this.theoryBreakdowns = const [],
    this.labBreakdowns = const [],
  });
}

class WhatIfSimulationResult {
  final AttendanceStats baseline;
  final AttendanceStats projected;
  final double percentageDelta;

  const WhatIfSimulationResult({
    required this.baseline,
    required this.projected,
    required this.percentageDelta,
  });
}

class FuturePredictionScenario {
  final String label;
  final int attendedMore;
  final int missedMore;
  final AttendanceStats projected;

  const FuturePredictionScenario({
    required this.label,
    required this.attendedMore,
    required this.missedMore,
    required this.projected,
  });
}

class StreakResult {
  final int currentStreak;
  final int longestStreak;

  const StreakResult({
    required this.currentStreak,
    required this.longestStreak,
  });
}

class DayAttendanceSummary {
  final String dateKey;
  final int present;
  final int proxy;
  final int absent;
  final int cancelled;
  final int pending;

  const DayAttendanceSummary({
    required this.dateKey,
    this.present = 0,
    this.proxy = 0,
    this.absent = 0,
    this.cancelled = 0,
    this.pending = 0,
  });

  int get conducted => present + absent;
  double get ratio => conducted == 0 ? 0.0 : present / conducted;
}

class AttendanceEngine {
  static AttendanceStats statsFromLectures(
    Iterable<LectureWithDetails> lectures, {
    double targetPercentage = 75.0,
  }) {
    int attended = 0;
    int proxy = 0;
    int missed = 0;
    int cancelled = 0;
    int pending = 0;

    for (final item in lectures) {
      switch (item.status) {
        case AttendanceStatus.present:
          attended++;
        case AttendanceStatus.proxy:
          attended++;
          proxy++;
        case AttendanceStatus.absent:
          missed++;
        case AttendanceStatus.cancelled:
          cancelled++;
        case AttendanceStatus.pending:
          pending++;
      }
    }

    return AttendanceStats.calculate(
      attended: attended,
      proxy: proxy,
      missed: missed,
      cancelled: cancelled,
      pending: pending,
      targetPercentage: targetPercentage,
    );
  }

  static SubjectAttendanceSummary computeSubjectSummary({
    required Subject subject,
    required List<LectureWithDetails> subjectLectures,
    required List<SubjectFaculty> subjectFaculties,
    required Map<String, Faculty> facultyMap,
    required double defaultTarget,
    required TheoryCalculationMode theoryMode,
    required LabCalculationMode labMode,
  }) {
    final subjectTarget = subject.targetPercentage ?? defaultTarget;
    final overallStats = statsFromLectures(
      subjectLectures,
      targetPercentage: subjectTarget,
    );

    final theoryLectures = subjectLectures
        .where((l) => l.lecture.type == LectureType.theory)
        .toList();
    final labLectures = subjectLectures
        .where((l) => l.lecture.type == LectureType.lab)
        .toList();

    final theorySfs = subjectFaculties
        .where((sf) => sf.role == LectureType.theory)
        .toList();
    final labSfs =
        subjectFaculties.where((sf) => sf.role == LectureType.lab).toList();

    AttendanceStats? combinedTheory;
    if (theoryMode == TheoryCalculationMode.combined ||
        theoryMode == TheoryCalculationMode.both) {
      if (theoryLectures.isNotEmpty || theorySfs.isNotEmpty) {
        combinedTheory = statsFromLectures(
          theoryLectures,
          targetPercentage: subjectTarget,
        );
      }
    }

    final theoryBreakdowns = <FacultyAttendanceBreakdown>[];
    if (theoryMode == TheoryCalculationMode.individual ||
        theoryMode == TheoryCalculationMode.both) {
      for (final sf in theorySfs) {
        final sfLectures = theoryLectures
            .where((l) => l.lecture.subjectFacultyId == sf.id)
            .toList();
        theoryBreakdowns.add(
          FacultyAttendanceBreakdown(
            subjectFaculty: sf,
            faculty: facultyMap[sf.facultyId],
            stats: statsFromLectures(
              sfLectures,
              targetPercentage: sf.targetPercentage ?? subjectTarget,
            ),
          ),
        );
      }
    }

    AttendanceStats? combinedLab;
    if (labMode == LabCalculationMode.combined ||
        labMode == LabCalculationMode.both) {
      if (labLectures.isNotEmpty || labSfs.isNotEmpty) {
        combinedLab = statsFromLectures(
          labLectures,
          targetPercentage: subjectTarget,
        );
      }
    }

    final labBreakdowns = <FacultyAttendanceBreakdown>[];
    if (labMode == LabCalculationMode.individual ||
        labMode == LabCalculationMode.both) {
      for (final sf in labSfs) {
        final sfLectures = labLectures
            .where((l) => l.lecture.subjectFacultyId == sf.id)
            .toList();
        labBreakdowns.add(
          FacultyAttendanceBreakdown(
            subjectFaculty: sf,
            faculty: facultyMap[sf.facultyId],
            stats: statsFromLectures(
              sfLectures,
              targetPercentage: sf.targetPercentage ?? subjectTarget,
            ),
          ),
        );
      }
    }

    return SubjectAttendanceSummary(
      subject: subject,
      overallStats: overallStats,
      combinedTheoryStats: combinedTheory,
      combinedLabStats: combinedLab,
      theoryBreakdowns: theoryBreakdowns,
      labBreakdowns: labBreakdowns,
    );
  }

  static WhatIfSimulationResult simulateWhatIf(
    AttendanceStats baseline, {
    int extraAttend = 0,
    int extraMiss = 0,
    int extraCancel = 0,
    double? customTarget,
  }) {
    final projected = AttendanceStats.calculate(
      attended: baseline.attended + math.max(0, extraAttend),
      proxy: baseline.proxy,
      missed: baseline.missed + math.max(0, extraMiss),
      cancelled: baseline.cancelled + math.max(0, extraCancel),
      pending: baseline.pending,
      targetPercentage: customTarget ?? baseline.targetPercentage,
    );
    return WhatIfSimulationResult(
      baseline: baseline,
      projected: projected,
      percentageDelta: projected.percentage - baseline.percentage,
    );
  }

  static List<FuturePredictionScenario> predictFutureScenarios(
    AttendanceStats baseline,
    int upcomingLectures,
  ) {
    final n = math.max(1, upcomingLectures);
    final scenarios = <FuturePredictionScenario>[
      FuturePredictionScenario(
        label: 'Attend all $n',
        attendedMore: n,
        missedMore: 0,
        projected: simulateWhatIf(baseline, extraAttend: n).projected,
      ),
      if (n >= 2)
        FuturePredictionScenario(
          label: 'Attend ${n - 1}, miss 1',
          attendedMore: n - 1,
          missedMore: 1,
          projected:
              simulateWhatIf(baseline, extraAttend: n - 1, extraMiss: 1)
                  .projected,
        ),
      if (n >= 4)
        FuturePredictionScenario(
          label: 'Attend ${n ~/ 2}, miss ${n - (n ~/ 2)}',
          attendedMore: n ~/ 2,
          missedMore: n - (n ~/ 2),
          projected: simulateWhatIf(
            baseline,
            extraAttend: n ~/ 2,
            extraMiss: n - (n ~/ 2),
          ).projected,
        ),
      FuturePredictionScenario(
        label: 'Miss all $n',
        attendedMore: 0,
        missedMore: n,
        projected: simulateWhatIf(baseline, extraMiss: n).projected,
      ),
    ];
    return scenarios;
  }

  static StreakResult computeStreaks(List<LectureWithDetails> lectures) {
    final conducted = lectures
        .where((l) =>
            l.status.isCountedAsAttended ||
            l.status == AttendanceStatus.absent)
        .toList()
      ..sort((a, b) {
        final dateCmp = a.lecture.date.compareTo(b.lecture.date);
        if (dateCmp != 0) return dateCmp;
        return a.lecture.startTimeMinutes
            .compareTo(b.lecture.startTimeMinutes);
      });

    int longest = 0;
    int running = 0;
    for (final item in conducted) {
      if (item.status.isCountedAsAttended) {
        running++;
        if (running > longest) longest = running;
      } else {
        running = 0;
      }
    }

    int current = 0;
    for (int i = conducted.length - 1; i >= 0; i--) {
      if (conducted[i].status.isCountedAsAttended) {
        current++;
      } else {
        break;
      }
    }

    return StreakResult(currentStreak: current, longestStreak: longest);
  }

  static Map<String, DayAttendanceSummary> computeDailyHeatmap(
    List<LectureWithDetails> lectures,
  ) {
    final buckets = <String, List<LectureWithDetails>>{};
    for (final l in lectures) {
      buckets.putIfAbsent(l.lecture.date, () => []).add(l);
    }
    return buckets.map((dateKey, list) {
      int p = 0, proxy = 0, a = 0, c = 0, pend = 0;
      for (final item in list) {
        switch (item.status) {
          case AttendanceStatus.present:
            p++;
          case AttendanceStatus.proxy:
            p++;
            proxy++;
          case AttendanceStatus.absent:
            a++;
          case AttendanceStatus.cancelled:
            c++;
          case AttendanceStatus.pending:
            pend++;
        }
      }
      return MapEntry(
        dateKey,
        DayAttendanceSummary(
          dateKey: dateKey,
          present: p,
          proxy: proxy,
          absent: a,
          cancelled: c,
          pending: pend,
        ),
      );
    });
  }
}
