import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/data/safebunk_repository.dart';
import 'package:safebunk/models/enums.dart';
import 'package:safebunk/models/models.dart';
import 'package:safebunk/services/attendance_engine.dart';

void main() {
  group('AttendanceStats calculations', () {
    test('handles zero conducted lectures safely and ignores cancelled/pending', () {
      final stats = AttendanceStats.calculate(
        attended: 0,
        missed: 0,
        cancelled: 4,
        pending: 2,
        targetPercentage: 75,
      );
      expect(stats.conducted, 0);
      expect(stats.percentage, 0.0);
      expect(stats.cancelled, 4);
      expect(stats.pending, 2);
      expect(stats.healthStatus, AttendanceHealthStatus.neutral);
      expect(stats.lecturesRequired, 1);
      expect(stats.maxSafeBunks, 0);
    });

    test('computes exact percentage and CEILING lectures required for 75% target', () {
      // 6 attended, 4 missed => 6/10 = 60%
      // Required N = CEIL((0.75 * 10 - 6) / (1 - 0.75)) = CEIL(1.5 / 0.25) = 6
      // Verify: (6 + 6) / (10 + 6) = 12 / 16 = 75.0%
      final stats = AttendanceStats.calculate(
        attended: 6,
        missed: 4,
        cancelled: 3, // never counted as conducted
        targetPercentage: 75,
      );
      expect(stats.conducted, 10);
      expect(stats.percentage, closeTo(60.0, 0.001));
      expect(stats.isEligible, isFalse);
      expect(stats.lecturesRequired, 6);
      expect(stats.maxSafeBunks, 0);
      expect(stats.healthStatus, AttendanceHealthStatus.below);
    });

    test('computes CEILING correctly for non-integer required values', () {
      // 5 attended, 3 missed => 5/8 = 62.5%, target 75%
      // N = CEIL((0.75 * 8 - 5) / 0.25) = CEIL(1 / 0.25) = 4 -> 9/12 = 75%
      // 7 attended, 3 missed => 7/10 = 70%, target 80%
      // N = CEIL((0.8 * 10 - 7) / 0.2) = CEIL(1 / 0.2) = 5 -> 12/15 = 80%
      // 7 attended, 4 missed => 7/11 = 63.63%, target 75%
      // N = CEIL((0.75 * 11 - 7) / 0.25) = CEIL(1.25 / 0.25) = 5 -> 12/16 = 75%
      // 8 attended, 4 missed => 8/12 = 66.67%, target 80%
      // N = CEIL((0.8 * 12 - 8) / 0.2) = CEIL(1.6 / 0.2) = 8
      // 5 attended, 2 missed => 5/7 = 71.42%, target 75%
      // N = CEIL((0.75 * 7 - 5) / 0.25) = CEIL(0.25 / 0.25) = 1 -> 6/8 = 75%
      // 1 attended, 1 missed => 50%, target 80%
      // N = CEIL((0.8 * 2 - 1) / 0.2) = CEIL(0.6 / 0.2) = 3 -> 4/5 = 80%
      // 2 attended, 2 missed => 50%, target 70%
      // N = CEIL((0.7 * 4 - 2) / 0.3) = CEIL(0.8 / 0.3) = CEIL(2.666) = 3 -> 5/7 = 71.4%
      final s = AttendanceStats.calculate(
        attended: 2,
        missed: 2,
        targetPercentage: 70,
      );
      expect(s.lecturesRequired, 3);
    });

    test('computes safe bunks accurately when above target', () {
      // 9 attended, 1 missed => 9/10 = 90%, target 75%
      // B = FLOOR((9 - 0.75 * 10) / 0.75) = FLOOR(1.5 / 0.75) = 2
      // Verify: 9 / (10 + 2) = 9/12 = 75.0%; 9/13 = 69.2%
      final stats = AttendanceStats.calculate(
        attended: 9,
        missed: 1,
        targetPercentage: 75,
      );
      expect(stats.isEligible, isTrue);
      expect(stats.maxSafeBunks, 2);
      expect(stats.lecturesRequired, 0);
      expect(stats.healthStatus, AttendanceHealthStatus.safe);
    });

    test('handles 100% target safely when missed > 0 and when missed == 0', () {
      final impossible = AttendanceStats.calculate(
        attended: 5,
        missed: 1,
        targetPercentage: 100,
      );
      expect(impossible.isTargetImpossible, isTrue);
      expect(impossible.isEligible, isFalse);
      expect(impossible.lecturesRequired, -1);
      expect(impossible.maxSafeBunks, 0);

      final perfect = AttendanceStats.calculate(
        attended: 5,
        missed: 0,
        targetPercentage: 100,
      );
      expect(perfect.isTargetImpossible, isFalse);
      expect(perfect.isEligible, isTrue);
      expect(perfect.maxSafeBunks, 0);
    });

    test('What-If simulator and future predictions reflect deltas accurately', () {
      final baseline = AttendanceStats.calculate(
        attended: 7,
        missed: 3,
        targetPercentage: 75,
      );
      final sim = AttendanceEngine.simulateWhatIf(
        baseline,
        extraAttend: 2,
        extraCancel: 5, // cancelled must not affect conducted
      );
      expect(sim.projected.conducted, 12);
      expect(sim.projected.attended, 9);
      expect(sim.projected.percentage, closeTo(75.0, 0.001));
      expect(sim.projected.isEligible, isTrue);

      final scenarios = AttendanceEngine.predictFutureScenarios(baseline, 4);
      expect(scenarios.length, 4);
      expect(scenarios.first.projected.attended, 11);
      expect(scenarios.first.projected.conducted, 14);
    });
  });

  group('Subject Theory & Lab mode calculations and streaks', () {
    test('computes combined and individual theory/lab stats simultaneously', () {
      final now = DateTime.now();
      final subj = Subject(
        id: 's1',
        semesterId: 'sem1',
        name: 'Computer Networks',
        shortName: 'CN',
        colorValue: 0xFF10B981,
        createdAt: now,
        updatedAt: now,
      );
      final f1 = Faculty(
        id: 'f1',
        name: 'Prof. JMP',
        shortCode: 'JMP',
        createdAt: now,
        updatedAt: now,
      );
      final f2 = Faculty(
        id: 'f2',
        name: 'Prof. BMG',
        shortCode: 'BMG',
        createdAt: now,
        updatedAt: now,
      );
      final sfTheory = SubjectFaculty(
        id: 'sf1',
        subjectId: 's1',
        facultyId: 'f1',
        role: LectureType.theory,
        createdAt: now,
        updatedAt: now,
      );
      final sfLab = SubjectFaculty(
        id: 'sf2',
        subjectId: 's1',
        facultyId: 'f2',
        role: LectureType.lab,
        labName: 'CN Lab',
        createdAt: now,
        updatedAt: now,
      );

      LectureWithDetails makeLec(
        String id,
        String date,
        LectureType type,
        SubjectFaculty sf,
        AttendanceStatus st,
      ) {
        return LectureWithDetails(
          lecture: Lecture(
            id: id,
            semesterId: 'sem1',
            subjectId: 's1',
            subjectFacultyId: sf.id,
            date: date,
            startTimeMinutes: 510,
            endTimeMinutes: 570,
            lectureNumber: 1,
            type: type,
            createdAt: now,
            updatedAt: now,
          ),
          attendance: AttendanceRecord(
            id: 'a_$id',
            lectureId: id,
            status: st,
            markedAt: now,
            updatedAt: now,
          ),
          subject: subj,
          subjectFaculty: sf,
          faculty: sf.facultyId == 'f1' ? f1 : f2,
        );
      }

      final lectures = [
        makeLec('l1', '2026-10-01', LectureType.theory, sfTheory,
            AttendanceStatus.present),
        makeLec('l2', '2026-10-02', LectureType.theory, sfTheory,
            AttendanceStatus.absent),
        makeLec('l3', '2026-10-03', LectureType.lab, sfLab,
            AttendanceStatus.present),
        makeLec('l4', '2026-10-04', LectureType.lab, sfLab,
            AttendanceStatus.cancelled),
      ];

      final summary = AttendanceEngine.computeSubjectSummary(
        subject: subj,
        subjectLectures: lectures,
        subjectFaculties: [sfTheory, sfLab],
        facultyMap: {'f1': f1, 'f2': f2},
        defaultTarget: 75,
        theoryMode: TheoryCalculationMode.both,
        labMode: LabCalculationMode.both,
      );

      expect(summary.overallStats.conducted, 3);
      expect(summary.overallStats.attended, 2);
      expect(summary.overallStats.cancelled, 1);
      expect(summary.combinedTheoryStats!.percentage, closeTo(50.0, 0.01));
      expect(summary.combinedLabStats!.percentage, closeTo(100.0, 0.01));
      expect(summary.theoryBreakdowns.single.stats.attended, 1);
      expect(summary.labBreakdowns.single.stats.attended, 1);

      final streaks = AttendanceEngine.computeStreaks(lectures);
      expect(streaks.currentStreak, 1);
      expect(streaks.longestStreak, 1);
    });
  });
}
