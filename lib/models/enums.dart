enum LectureType {
  theory('theory', 'Theory'),
  lab('lab', 'Lab');

  const LectureType(this.value, this.label);
  final String value;
  final String label;

  static LectureType fromString(String? value) {
    return LectureType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => LectureType.theory,
    );
  }
}

enum TimetableEntryType {
  theory('theory', 'Theory'),
  lab('lab', 'Lab'),
  recess('recess', 'Break / Recess');

  const TimetableEntryType(this.value, this.label);
  final String value;
  final String label;

  static TimetableEntryType fromString(String? value) {
    return TimetableEntryType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TimetableEntryType.theory,
    );
  }
}

enum AttendanceStatus {
  pending('pending', 'Pending'),
  present('present', 'Present'),
  absent('absent', 'Absent'),
  cancelled('cancelled', 'Cancelled');

  const AttendanceStatus(this.value, this.label);
  final String value;
  final String label;

  static AttendanceStatus fromString(String? value) {
    return AttendanceStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => AttendanceStatus.pending,
    );
  }
}

enum TheoryCalculationMode {
  combined('combined', 'Combined Subject Only'),
  individual('individual', 'Individual Faculty Only'),
  both('both', 'Both Combined & Individual');

  const TheoryCalculationMode(this.value, this.label);
  final String value;
  final String label;

  static TheoryCalculationMode fromString(String? value) {
    return TheoryCalculationMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TheoryCalculationMode.both,
    );
  }
}

enum LabCalculationMode {
  individual('individual', 'Individual Lab Only'),
  combined('combined', 'Combined Subject Labs Only'),
  both('both', 'Both Individual & Combined');

  const LabCalculationMode(this.value, this.label);
  final String value;
  final String label;

  static LabCalculationMode fromString(String? value) {
    return LabCalculationMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => LabCalculationMode.both,
    );
  }
}

enum NotificationPersonality {
  sarcastic('sarcastic', 'Sarcastic', 'Funny, savage & witty'),
  friendly('friendly', 'Friendly', 'Gentle & supportive'),
  strict('strict', 'Strict', 'Serious & disciplined'),
  motivational('motivational', 'Motivational', 'Encouraging & positive');

  const NotificationPersonality(this.value, this.label, this.tagline);
  final String value;
  final String label;
  final String tagline;

  static NotificationPersonality fromString(String? value) {
    return NotificationPersonality.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NotificationPersonality.sarcastic,
    );
  }
}

enum NotificationCategory {
  upcomingLecture('upcoming_lecture', 'Upcoming Lecture Reminders'),
  dailyTimetable('daily_timetable', 'Daily Timetable Briefing'),
  lowAttendance('low_attendance', 'Low Attendance Alerts'),
  criticalAttendance('critical_attendance', 'Critical Attendance Alerts'),
  safeBunkWarning('safe_bunk_warning', 'Safe-Bunk Warnings'),
  streak('streak', 'Attendance Streak Milestones'),
  endOfDaySummary('end_of_day_summary', 'End-of-Day Summary'),
  missingNotes('missing_notes', 'Missing Lecture Notes Reminders'),
  timetableActivated('timetable_activated', 'Timetable Activation Alerts');

  const NotificationCategory(this.value, this.label);
  final String value;
  final String label;

  static NotificationCategory fromString(String? value) {
    return NotificationCategory.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NotificationCategory.upcomingLecture,
    );
  }
}

enum SafeBunkThemeId {
  mintDefault('mint_default', 'Mint Fresh', 'SafeBunk classic mint identity'),
  peachyCozy('peachy_cozy', 'Peachy Cozy', 'Warm peach, cream & coral'),
  lavenderDream('lavender_dream', 'Lavender Dream', 'Soft lavender, lilac & tranquil'),
  midnightMochi('midnight_mochi', 'Midnight Mochi', 'Deep midnight plum & lavender glow'),
  midnightDark('midnight_dark', 'Midnight Dark', 'High-contrast dark & electric blue'),
  systemDefault('system_default', 'System Default', 'Follows Android light/dark mode');

  const SafeBunkThemeId(this.value, this.label, this.description);
  final String value;
  final String label;
  final String description;

  static SafeBunkThemeId fromString(String? value) {
    return SafeBunkThemeId.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SafeBunkThemeId.mintDefault,
    );
  }
}

enum AttendanceHealthStatus {
  safe,
  approaching,
  below,
  neutral,
}

enum NoteBlockType {
  paragraph('paragraph'),
  heading1('h1'),
  heading2('h2'),
  bullet('bullet'),
  numbered('numbered'),
  highlight('highlight');

  const NoteBlockType(this.value);
  final String value;

  static NoteBlockType fromString(String? value) {
    return NoteBlockType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NoteBlockType.paragraph,
    );
  }
}
