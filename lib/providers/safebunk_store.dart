import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/safebunk_repository.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../services/attendance_engine.dart';
import '../services/biometric_auth_service.dart';
import '../services/cloud_sync_service.dart';
import '../services/notification_service.dart';
import '../utils/time_utils.dart';

class ProxyHelperSummary {
  final String name;
  final List<LectureWithDetails> lectures;

  const ProxyHelperSummary({
    required this.name,
    required this.lectures,
  });

  int get count => lectures.length;
}

class SafeBunkStore extends ChangeNotifier {
  final SafeBunkRepository repository;
  final NotificationService notificationService;
  final CloudSyncService cloudSyncService;
  final BiometricAuthService biometricAuthService;

  bool _isLoading = true;
  String? _errorMessage;
  bool _superModeEnabled = false;
  bool _isAuthenticatingSuperMode = false;

  UserProfile? _user;
  AppSettings _appSettings = AppSettings.defaults();
  NotificationSettings _notificationSettings = NotificationSettings.defaults();
  List<Semester> _semesters = [];
  Semester? _activeSemester;

  List<Subject> _subjects = [];
  List<Subject> _archivedSubjects = [];
  List<Faculty> _faculties = [];
  List<SubjectFaculty> _subjectFaculties = [];

  List<Timetable> _timetables = [];
  Timetable? _activeTimetable;
  List<TimetableEntry> _activeTimetableEntries = [];

  List<Lecture> _lectures = [];
  Map<String, AttendanceRecord> _attendanceByLectureId = {};

  String _selectedDateKey = TimeUtils.formatDateKey(DateTime.now());
  int _selectedNavIndex = 0;

  SafeBunkStore({
    required this.repository,
    required this.notificationService,
    required this.cloudSyncService,
    BiometricAuthService? biometricAuthService,
  }) : biometricAuthService = biometricAuthService ?? BiometricAuthService();

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get superModeEnabled => _superModeEnabled;
  UserProfile? get user => _user;
  AppSettings get appSettings => _appSettings;
  NotificationSettings get notificationSettings => _notificationSettings;
  List<Semester> get semesters => _semesters;
  Semester? get activeSemester => _activeSemester;
  List<Subject> get subjects => _subjects;
  List<Subject> get archivedSubjects => _archivedSubjects;
  List<Faculty> get faculties => _faculties;
  List<SubjectFaculty> get subjectFaculties => _subjectFaculties;
  List<Timetable> get timetables => _timetables;
  Timetable? get activeTimetable => _activeTimetable;
  List<TimetableEntry> get activeTimetableEntries => _activeTimetableEntries;
  List<Lecture> get lectures => _lectures;
  String get selectedDateKey => _selectedDateKey;
  int get selectedNavIndex => _selectedNavIndex;

  Map<String, Subject> get subjectMap => {
        for (final s in [..._subjects, ..._archivedSubjects]) s.id: s,
      };
  Map<String, Faculty> get facultyMap => {for (final f in _faculties) f.id: f};
  Map<String, SubjectFaculty> get subjectFacultyMap =>
      {for (final sf in _subjectFaculties) sf.id: sf};

  void setNavIndex(int index) {
    if (_selectedNavIndex == index) return;
    _selectedNavIndex = index;
    notifyListeners();
  }

  /// Unlocks Super Mode via biometric/device authentication, or locks back to
  /// Normal Mode if already unlocked.
  Future<BiometricAuthResult> toggleSuperMode() async {
    if (_superModeEnabled) {
      _superModeEnabled = false;
      notifyListeners();
      return const BiometricAuthResult(authenticated: true);
    }

    if (_isAuthenticatingSuperMode) {
      return const BiometricAuthResult(authenticated: false);
    }

    _isAuthenticatingSuperMode = true;
    try {
      final result = await biometricAuthService.authenticateForSuperMode();
      if (result.authenticated) {
        _superModeEnabled = true;
        notifyListeners();
      }
      return result;
    } finally {
      _isAuthenticatingSuperMode = false;
    }
  }

  /// Immediately returns to Normal Mode when the app goes to the background.
  void lockSuperMode() {
    if (!_superModeEnabled || _isAuthenticatingSuperMode) return;
    _superModeEnabled = false;
    notifyListeners();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      await repository.ensureInitialized();
      await notificationService.initialize();
      await cloudSyncService.initialize();
      await _reloadAll();
      await ensureDailyScheduleGenerated(_selectedDateKey, notify: false);
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadAll() async {
    _user = await repository.getUserProfile();
    _appSettings = await repository.getAppSettings();
    _notificationSettings = await repository.getNotificationSettings();
    _semesters = await repository.getSemesters();

    _activeSemester = _semesters.firstWhere(
      (s) => s.id == _appSettings.activeSemesterId,
      orElse: () => _semesters.firstWhere(
        (s) => s.isActive,
        orElse: () => _semesters.first,
      ),
    );

    final semId = _activeSemester!.id;
    final allSubjects = await repository.getSubjects(semId, includeArchived: true);
    _subjects = allSubjects.where((s) => !s.isArchived).toList();
    _archivedSubjects = allSubjects.where((s) => s.isArchived).toList();
    _faculties = await repository.getFaculties();
    _subjectFaculties = await repository.getSubjectFaculties(semesterId: semId);

    _timetables = await repository.getTimetables(semId);
    _activeTimetable = _timetables.cast<Timetable?>().firstWhere(
          (t) => t!.isActive && !t.isArchived,
          orElse: () => null,
        );
    _activeTimetableEntries = _activeTimetable != null
        ? await repository.getTimetableEntries(_activeTimetable!.id)
        : [];

    _lectures = await repository.getAllLectures(semId);
    final attList = await repository.getAllAttendanceForSemester(semId);
    _attendanceByLectureId = {for (final a in attList) a.lectureId: a};
  }

  Future<void> refresh() async {
    await _reloadAll();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Computed Details & Attendance Engine Helpers
  // ---------------------------------------------------------------------------

  List<LectureWithDetails> get allLectureDetails {
    final sMap = subjectMap;
    final sfMap = subjectFacultyMap;
    final fMap = facultyMap;

    return _lectures.map((lec) {
      final sf = lec.subjectFacultyId != null ? sfMap[lec.subjectFacultyId] : null;
      final fac = sf != null ? fMap[sf.facultyId] : null;
      return LectureWithDetails(
        lecture: lec,
        attendance: _attendanceByLectureId[lec.id],
        subject: sMap[lec.subjectId],
        subjectFaculty: sf,
        faculty: fac,
      );
    }).toList();
  }

  List<LectureWithDetails> lecturesForDate(String dateKey) {
    final list = allLectureDetails
        .where((item) => item.lecture.date == dateKey)
        .toList()
      ..sort((a, b) =>
          a.lecture.startTimeMinutes.compareTo(b.lecture.startTimeMinutes));
    return list;
  }

  List<LectureWithDetails> get todaysLectures =>
      lecturesForDate(TimeUtils.formatDateKey(DateTime.now()));

  List<SubjectAttendanceSummary> get subjectSummaries {
    final details = allLectureDetails;
    final fMap = facultyMap;
    return _subjects.map((subject) {
      final subjLectures =
          details.where((d) => d.lecture.subjectId == subject.id).toList();
      final subjFacs = _subjectFaculties
          .where((sf) => sf.subjectId == subject.id)
          .toList();
      return AttendanceEngine.computeSubjectSummary(
        subject: subject,
        subjectLectures: subjLectures,
        subjectFaculties: subjFacs,
        facultyMap: fMap,
        defaultTarget: _appSettings.defaultTargetPercentage,
        theoryMode: _appSettings.theoryMode,
        labMode: _appSettings.labMode,
      );
    }).toList();
  }

  SubjectAttendanceSummary? summaryForSubject(String subjectId) {
    for (final s in subjectSummaries) {
      if (s.subject.id == subjectId) return s;
    }
    return null;
  }

  AttendanceStats get overallStats {
    return AttendanceEngine.statsFromLectures(
      allLectureDetails,
      targetPercentage: _appSettings.defaultTargetPercentage,
    );
  }

  StreakResult get streaks =>
      AttendanceEngine.computeStreaks(allLectureDetails);

  Map<String, DayAttendanceSummary> get calendarHeatmap =>
      AttendanceEngine.computeDailyHeatmap(allLectureDetails);

  static String _preferredDisplayName(String existing, String candidate) {
    final existingHasUpper =
        existing.isNotEmpty && existing[0] == existing[0].toUpperCase();
    final candidateHasUpper =
        candidate.isNotEmpty && candidate[0] == candidate[0].toUpperCase();
    if (!existingHasUpper && candidateHasUpper) return candidate;
    return existing;
  }

  /// Distinct proxy helper names sorted by most frequent (for quick-select chips).
  List<String> get knownProxyNames {
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final item in allLectureDetails) {
      if (item.status != AttendanceStatus.proxy) continue;
      final trimmed = item.proxyBy.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      display[key] = display.containsKey(key)
          ? _preferredDisplayName(display[key]!, trimmed)
          : trimmed;
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final cmp = counts[b]!.compareTo(counts[a]!);
        return cmp != 0 ? cmp : display[a]!.compareTo(display[b]!);
      });
    return keys.map((k) => display[k]!).toList();
  }

  /// Grouped summary of who covered proxies and how many times (Super Mode only).
  List<ProxyHelperSummary> get proxyHelperSummaries {
    final buckets = <String, List<LectureWithDetails>>{};
    final display = <String, String>{};
    for (final item in allLectureDetails) {
      if (item.status != AttendanceStatus.proxy) continue;
      final trimmed = item.proxyBy.trim();
      final key = trimmed.isEmpty ? '__unspecified__' : trimmed.toLowerCase();
      final candidate = trimmed.isEmpty ? 'Unspecified' : trimmed;
      display[key] = display.containsKey(key)
          ? _preferredDisplayName(display[key]!, candidate)
          : candidate;
      buckets.putIfAbsent(key, () => []).add(item);
    }
    final result = buckets.entries.map((entry) {
      final list = List<LectureWithDetails>.from(entry.value)
        ..sort((a, b) {
          final d = b.lecture.date.compareTo(a.lecture.date);
          return d != 0
              ? d
              : b.lecture.startTimeMinutes
                  .compareTo(a.lecture.startTimeMinutes);
        });
      return ProxyHelperSummary(name: display[entry.key]!, lectures: list);
    }).toList()
      ..sort((a, b) {
        final cmp = b.count.compareTo(a.count);
        if (cmp != 0) return cmp;
        if (a.name == 'Unspecified') return 1;
        if (b.name == 'Unspecified') return -1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return result;
  }

  // ---------------------------------------------------------------------------
  // Date Selection & Daily Lecture Generation
  // ---------------------------------------------------------------------------

  Future<void> setSelectedDate(String dateKey) async {
    _selectedDateKey = dateKey;
    await ensureDailyScheduleGenerated(dateKey, notify: false);
    notifyListeners();
  }

  Future<void> ensureDailyScheduleGenerated(
    String dateKey, {
    bool notify = true,
  }) async {
    final sem = _activeSemester;
    if (sem == null || !_appSettings.autoGenerateDailyLectures) return;
    await repository.ensureDailyLecturesFromActiveTimetable(
      semesterId: sem.id,
      dateKey: dateKey,
    );
    _lectures = await repository.getAllLectures(sem.id);
    final attList = await repository.getAllAttendanceForSemester(sem.id);
    _attendanceByLectureId = {for (final a in attList) a.lectureId: a};
    if (notify) notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Attendance Actions
  // ---------------------------------------------------------------------------

  Future<void> markLectureAttendance(
    String lectureId,
    AttendanceStatus status, {
    String remarks = '',
    String proxyBy = '',
  }) async {
    final record = await repository.markAttendance(
      lectureId: lectureId,
      status: status,
      remarks: remarks,
      proxyBy: proxyBy,
    );
    _attendanceByLectureId[lectureId] = record;
    notifyListeners();

    await _evaluateSmartNotificationsForLecture(lectureId, status);
  }

  Future<void> markBulkAttendance(
    List<String> lectureIds,
    AttendanceStatus status, {
    String proxyBy = '',
  }) async {
    if (lectureIds.isEmpty) return;
    await repository.markBulkAttendance(lectureIds, status, proxyBy: proxyBy);
    final semId = _activeSemester!.id;
    final attList = await repository.getAllAttendanceForSemester(semId);
    _attendanceByLectureId = {for (final a in attList) a.lectureId: a};
    notifyListeners();
  }

  Future<void> quickMarkSubject(
    String subjectId,
    AttendanceStatus status, {
    String? subjectFacultyId,
    String proxyBy = '',
  }) async {
    final sem = _activeSemester;
    if (sem == null) return;
    final lec = await repository.quickMarkSubjectAttendance(
      semesterId: sem.id,
      subjectId: subjectId,
      subjectFacultyId: subjectFacultyId,
      status: status,
      proxyBy: proxyBy,
    );
    await _reloadAll();
    notifyListeners();
    await _evaluateSmartNotificationsForLecture(lec.id, status);
  }

  Future<Lecture> addExtraOrManualLecture({
    required String subjectId,
    String? subjectFacultyId,
    required String dateKey,
    required int startTimeMinutes,
    required int endTimeMinutes,
    required LectureType type,
    String roomNumber = '',
    String topic = '',
    AttendanceStatus initialStatus = AttendanceStatus.pending,
    String proxyBy = '',
    bool isRescheduled = false,
  }) async {
    final sem = _activeSemester!;
    final lec = await repository.createExtraOrManualLecture(
      semesterId: sem.id,
      subjectId: subjectId,
      subjectFacultyId: subjectFacultyId,
      date: dateKey,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
      type: type,
      roomNumber: roomNumber,
      topic: topic,
      initialStatus: initialStatus,
      proxyBy: proxyBy,
      isRescheduled: isRescheduled,
    );
    await _reloadAll();
    notifyListeners();
    return lec;
  }

  Future<void> updateLecture(Lecture lecture) async {
    await repository.updateLecture(lecture);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteLecture(String lectureId) async {
    await repository.deleteLecture(lectureId);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> _evaluateSmartNotificationsForLecture(
    String lectureId,
    AttendanceStatus status,
  ) async {
    final lecture = _lectures.cast<Lecture?>().firstWhere(
          (l) => l!.id == lectureId,
          orElse: () => null,
        );
    if (lecture == null) return;
    final summary = summaryForSubject(lecture.subjectId);
    if (summary == null) return;
    final st = summary.overallStats;

    if (status == AttendanceStatus.absent && st.conducted > 0) {
      if (st.percentage < st.targetPercentage - 10) {
        final payload = NotificationService.buildMessage(
          category: NotificationCategory.criticalAttendance,
          personality: _notificationSettings.personality,
          subjectName: summary.subject.name,
          percentage: st.percentage,
          needed: st.lecturesRequired > 0 ? st.lecturesRequired : 1,
        );
        await notificationService.showImmediate(
          id: summary.subject.id.hashCode & 0x7FFFFFFF,
          payload: payload,
          settings: _notificationSettings,
          dedupKey: 'crit_${summary.subject.id}',
        );
      } else if (!st.isEligible) {
        final payload = NotificationService.buildMessage(
          category: NotificationCategory.lowAttendance,
          personality: _notificationSettings.personality,
          subjectName: summary.subject.name,
          percentage: st.percentage,
          needed: st.lecturesRequired > 0 ? st.lecturesRequired : 1,
        );
        await notificationService.showImmediate(
          id: (summary.subject.id.hashCode + 1) & 0x7FFFFFFF,
          payload: payload,
          settings: _notificationSettings,
          dedupKey: 'low_${summary.subject.id}',
        );
      }
    } else if (status.isCountedAsAttended) {
      final currentStreak = streaks.currentStreak;
      if (currentStreak > 0 && currentStreak % 5 == 0) {
        final payload = NotificationService.buildMessage(
          category: NotificationCategory.streak,
          personality: _notificationSettings.personality,
          streak: currentStreak,
        );
        await notificationService.showImmediate(
          id: 9000 + currentStreak,
          payload: payload,
          settings: _notificationSettings,
          dedupKey: 'streak_$currentStreak',
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Subjects & Faculties
  // ---------------------------------------------------------------------------

  Future<Subject> saveSubject({
    String? id,
    required String name,
    required String shortName,
    required int colorValue,
    double? targetPercentage,
    String description = '',
  }) async {
    final now = DateTime.now();
    final existing = id != null ? subjectMap[id] : null;
    final subject = existing != null
        ? existing.copyWith(
            name: name.trim(),
            shortName: shortName.trim(),
            colorValue: colorValue,
            targetPercentage: targetPercentage,
            clearTargetPercentage: targetPercentage == null,
            description: description.trim(),
            updatedAt: now,
          )
        : Subject(
            id: repository.newId(),
            semesterId: _activeSemester!.id,
            name: name.trim(),
            shortName: shortName.trim(),
            colorValue: colorValue,
            targetPercentage: targetPercentage,
            description: description.trim(),
            sortOrder: _subjects.length,
            createdAt: now,
            updatedAt: now,
          );
    await repository.upsertSubject(subject);
    await _reloadAll();
    notifyListeners();
    return subject;
  }

  Future<bool> deleteOrArchiveSubject(String subjectId) async {
    final hardDeleted = await repository.deleteOrArchiveSubject(subjectId);
    await _reloadAll();
    notifyListeners();
    return hardDeleted;
  }

  Future<void> restoreArchivedSubject(Subject subject) async {
    await repository.upsertSubject(subject.copyWith(isArchived: false));
    await _reloadAll();
    notifyListeners();
  }

  Future<SubjectFaculty> assignFacultyToSubject({
    String? existingLinkId,
    required String subjectId,
    Faculty? existingFaculty,
    String? newFacultyName,
    String? newFacultyCode,
    String newFacultyDepartment = '',
    String newFacultyEmail = '',
    required LectureType role,
    String labName = '',
    String roomNumber = '',
    double? targetPercentage,
  }) async {
    final now = DateTime.now();
    Faculty faculty;
    if (existingFaculty != null) {
      faculty = existingFaculty;
    } else {
      final name = (newFacultyName ?? '').trim();
      final code = (newFacultyCode ?? '').trim().isNotEmpty
          ? newFacultyCode!.trim().toUpperCase()
          : name
              .split(RegExp(r'\s+'))
              .where((p) => p.isNotEmpty)
              .map((p) => p[0].toUpperCase())
              .take(3)
              .join();
      faculty = Faculty(
        id: repository.newId(),
        name: name,
        shortCode: code,
        department: newFacultyDepartment.trim(),
        email: newFacultyEmail.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await repository.upsertFaculty(faculty);
    }

    final sf = SubjectFaculty(
      id: existingLinkId ?? repository.newId(),
      subjectId: subjectId,
      facultyId: faculty.id,
      role: role,
      labName: labName.trim(),
      roomNumber: roomNumber.trim(),
      targetPercentage: targetPercentage,
      createdAt: now,
      updatedAt: now,
    );
    await repository.upsertSubjectFaculty(sf);
    await _reloadAll();
    notifyListeners();
    return sf;
  }

  Future<Faculty> saveFaculty({
    String? id,
    required String name,
    String shortCode = '',
    String email = '',
    String department = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final trimmedName = name.trim();
    final computedCode = shortCode.trim().isNotEmpty
        ? shortCode.trim().toUpperCase()
        : trimmedName
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .map((p) => p[0].toUpperCase())
            .take(3)
            .join();
    final existing = id != null ? facultyMap[id] : null;
    final faculty = existing != null
        ? existing.copyWith(
            name: trimmedName,
            shortCode: computedCode,
            email: email.trim(),
            department: department.trim(),
            notes: notes.trim(),
            updatedAt: now,
          )
        : Faculty(
            id: repository.newId(),
            name: trimmedName,
            shortCode: computedCode,
            email: email.trim(),
            department: department.trim(),
            notes: notes.trim(),
            createdAt: now,
            updatedAt: now,
          );
    await repository.upsertFaculty(faculty);
    await _reloadAll();
    notifyListeners();
    return faculty;
  }

  Future<void> updateFaculty(Faculty faculty) async {
    await repository.upsertFaculty(faculty);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteFaculty(String facultyId) async {
    await repository.deleteFaculty(facultyId);
    await _reloadAll();
    notifyListeners();
  }

  Future<SubjectFaculty> saveSubjectFacultyMapping({
    String? id,
    required String subjectId,
    required String facultyId,
    required LectureType role,
    String labName = '',
    String roomNumber = '',
    double? targetPercentage,
  }) async {
    final now = DateTime.now();
    final existing = id != null ? subjectFacultyMap[id] : null;
    final sf = existing != null
        ? existing.copyWith(
            subjectId: subjectId,
            facultyId: facultyId,
            role: role,
            labName: labName.trim(),
            roomNumber: roomNumber.trim(),
            targetPercentage: targetPercentage,
            clearTargetPercentage: targetPercentage == null,
            updatedAt: now,
          )
        : SubjectFaculty(
            id: repository.newId(),
            subjectId: subjectId,
            facultyId: facultyId,
            role: role,
            labName: labName.trim(),
            roomNumber: roomNumber.trim(),
            targetPercentage: targetPercentage,
            createdAt: now,
            updatedAt: now,
          );
    await repository.upsertSubjectFaculty(sf);
    await _reloadAll();
    notifyListeners();
    return sf;
  }

  Future<void> removeSubjectFaculty(String subjectFacultyId) async {
    await repository.deleteSubjectFaculty(subjectFacultyId);
    await _reloadAll();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Timetables & Versioning
  // ---------------------------------------------------------------------------

  Future<Timetable> createTimetable({
    required String name,
    String description = '',
    bool activateImmediately = true,
  }) async {
    final semId = _activeSemester!.id;
    final maxVer = _timetables.fold<int>(
      0,
      (prev, t) => t.version > prev ? t.version : prev,
    );
    final now = DateTime.now();
    final tt = Timetable(
      id: repository.newId(),
      semesterId: semId,
      name: name.trim(),
      version: maxVer + 1,
      description: description.trim(),
      isActive: activateImmediately,
      createdAt: now,
      updatedAt: now,
    );
    await repository.upsertTimetable(tt);
    await _reloadAll();
    if (activateImmediately) {
      await ensureDailyScheduleGenerated(_selectedDateKey, notify: false);
    }
    notifyListeners();
    return tt;
  }

  Future<void> renameTimetable(Timetable timetable, String newName) async {
    await repository.upsertTimetable(timetable.copyWith(name: newName.trim()));
    await _reloadAll();
    notifyListeners();
  }

  Future<void> activateTimetable(String timetableId) async {
    await repository.activateTimetable(_activeSemester!.id, timetableId);
    await _reloadAll();
    await ensureDailyScheduleGenerated(_selectedDateKey, notify: false);
    notifyListeners();

    final payload = NotificationService.buildMessage(
      category: NotificationCategory.timetableActivated,
      personality: _notificationSettings.personality,
    );
    await notificationService.showImmediate(
      id: timetableId.hashCode & 0x7FFFFFFF,
      payload: payload,
      settings: _notificationSettings,
      dedupKey: 'tt_act_$timetableId',
    );
  }

  Future<Timetable> duplicateTimetable(String sourceId, {String? newName}) async {
    final copy = await repository.duplicateTimetable(sourceId, newName: newName);
    await _reloadAll();
    notifyListeners();
    return copy;
  }

  Future<void> archiveTimetable(String timetableId, bool archived) async {
    await repository.archiveTimetable(timetableId, archived);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteTimetable(String timetableId) async {
    await repository.deleteTimetable(timetableId);
    await _reloadAll();
    notifyListeners();
  }

  Future<List<TimetableEntry>> entriesForTimetable(String timetableId) {
    return repository.getTimetableEntries(timetableId);
  }

  Future<void> saveTimetableEntry(TimetableEntry entry) async {
    await repository.upsertTimetableEntry(entry);
    await _reloadAll();
    if (_activeTimetable?.id == entry.timetableId) {
      await ensureDailyScheduleGenerated(_selectedDateKey, notify: false);
    }
    notifyListeners();
  }

  Future<void> deleteTimetableEntry(String entryId) async {
    await repository.deleteTimetableEntry(entryId);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> reorderDayEntries(
    String timetableId,
    int dayOfWeek,
    List<TimetableEntry> reordered,
  ) async {
    await repository.reorderDayEntries(timetableId, dayOfWeek, reordered);
    await _reloadAll();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Semesters, Settings, Notifications & Sync
  // ---------------------------------------------------------------------------

  Future<void> createSemester({
    required String name,
    required String startDate,
    required String endDate,
    bool activate = true,
  }) async {
    final now = DateTime.now();
    final user = _user ?? await repository.getUserProfile();
    final sem = Semester(
      id: repository.newId(),
      userId: user.id,
      name: name.trim(),
      startDate: startDate,
      endDate: endDate,
      isActive: activate,
      createdAt: now,
      updatedAt: now,
    );
    await repository.upsertSemester(sem);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> activateSemester(String semesterId) async {
    await repository.activateSemester(semesterId);
    await _reloadAll();
    await ensureDailyScheduleGenerated(_selectedDateKey, notify: false);
    notifyListeners();
  }

  Future<void> updateAppSettings(AppSettings updated) async {
    _appSettings = updated.copyWith(updatedAt: DateTime.now());
    await repository.saveAppSettings(_appSettings);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(
      'default_target_percentage',
      _appSettings.defaultTargetPercentage,
    );
    notifyListeners();
  }

  Future<void> updateNotificationSettings(NotificationSettings updated) async {
    _notificationSettings = updated.copyWith(updatedAt: DateTime.now());
    await repository.saveNotificationSettings(_notificationSettings);
    notifyListeners();
  }

  Future<void> updateUserProfile(UserProfile updated) async {
    await repository.saveUserProfile(updated);
    _user = updated;
    notifyListeners();
  }

  Future<String> exportBackupJsonString() async {
    final str = await repository.exportBackupString();
    await _reloadAll();
    notifyListeners();
    return str;
  }

  Future<void> restoreBackupFromMap(Map<String, dynamic> data) async {
    await repository.restoreFromBackupJson(data);
    await _reloadAll();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Optional Sample Workspace Seeder (user-triggered quick start)
  // ---------------------------------------------------------------------------

  Future<void> seedDemoSemesterData() async {
    if (_subjects.isNotEmpty) return;
    final now = DateTime.now();
    final semId = _activeSemester!.id;

    final cn = await saveSubject(
      name: 'Computer Networks',
      shortName: 'CN',
      colorValue: 0xFF10B981,
      description: 'OSI model, TCP/IP, routing & network security',
    );
    final web = await saveSubject(
      name: 'Web Development',
      shortName: 'WEB',
      colorValue: 0xFF3B82F6,
      description: 'Full-stack web architecture & REST APIs',
    );
    final ac = await saveSubject(
      name: 'Advanced Computing',
      shortName: 'AC',
      colorValue: 0xFF8B5CF6,
      description: 'Distributed algorithms & parallel systems',
    );

    final sfCnTheory = await assignFacultyToSubject(
      subjectId: cn.id,
      newFacultyName: 'Prof. J. M. Patel',
      newFacultyCode: 'JMP',
      role: LectureType.theory,
      roomNumber: 'CR-301',
    );
    final sfCnLab = await assignFacultyToSubject(
      subjectId: cn.id,
      newFacultyName: 'Prof. B. M. Gupta',
      newFacultyCode: 'BMG',
      role: LectureType.lab,
      labName: 'CN Network Lab',
      roomNumber: 'LAB-2',
    );
    final sfWebTheory = await assignFacultyToSubject(
      subjectId: web.id,
      newFacultyName: 'Prof. A. P. Verma',
      newFacultyCode: 'APV',
      role: LectureType.theory,
      roomNumber: 'CR-304',
    );
    final sfAcTheory = await assignFacultyToSubject(
      subjectId: ac.id,
      newFacultyName: 'Dr. A. K. Gupta',
      newFacultyCode: 'AKG',
      role: LectureType.theory,
      roomNumber: 'CR-202',
    );

    final tt = await createTimetable(
      name: 'Semester Regular v1',
      description: 'Default weekly lecture & lab schedule',
      activateImmediately: true,
    );

    for (int day = 1; day <= 5; day++) {
      await repository.upsertTimetableEntry(
        TimetableEntry(
          id: repository.newId(),
          timetableId: tt.id,
          dayOfWeek: day,
          entryType: TimetableEntryType.theory,
          subjectId: cn.id,
          subjectFacultyId: sfCnTheory.id,
          startTimeMinutes: 8 * 60 + 30,
          endTimeMinutes: 9 * 60 + 30,
          roomNumber: 'CR-301',
          sortOrder: 0,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repository.upsertTimetableEntry(
        TimetableEntry(
          id: repository.newId(),
          timetableId: tt.id,
          dayOfWeek: day,
          entryType: TimetableEntryType.theory,
          subjectId: web.id,
          subjectFacultyId: sfWebTheory.id,
          startTimeMinutes: 9 * 60 + 30,
          endTimeMinutes: 10 * 60 + 30,
          roomNumber: 'CR-304',
          sortOrder: 1,
          createdAt: now,
          updatedAt: now,
        ),
      );
      if (day == 1 || day == 3) {
        await repository.upsertTimetableEntry(
          TimetableEntry(
            id: repository.newId(),
            timetableId: tt.id,
            dayOfWeek: day,
            entryType: TimetableEntryType.lab,
            subjectId: cn.id,
            subjectFacultyId: sfCnLab.id,
            startTimeMinutes: 10 * 60 + 30,
            endTimeMinutes: 11 * 60 + 30,
            roomNumber: 'LAB-2',
            sortOrder: 2,
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await repository.upsertTimetableEntry(
          TimetableEntry(
            id: repository.newId(),
            timetableId: tt.id,
            dayOfWeek: day,
            entryType: TimetableEntryType.recess,
            titleOverride: 'Short Break',
            startTimeMinutes: 10 * 60 + 30,
            endTimeMinutes: 11 * 60,
            sortOrder: 2,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      await repository.upsertTimetableEntry(
        TimetableEntry(
          id: repository.newId(),
          timetableId: tt.id,
          dayOfWeek: day,
          entryType: TimetableEntryType.theory,
          subjectId: ac.id,
          subjectFacultyId: sfAcTheory.id,
          startTimeMinutes: 11 * 60 + 30,
          endTimeMinutes: 12 * 60 + 30,
          roomNumber: 'CR-202',
          sortOrder: 3,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    // Seed a few recent historical days so user immediately sees real analytics
    for (int daysAgo = 5; daysAgo >= 1; daysAgo--) {
      final dateKey =
          TimeUtils.formatDateKey(now.subtract(Duration(days: daysAgo)));
      final lecs = await repository.ensureDailyLecturesFromActiveTimetable(
        semesterId: semId,
        dateKey: dateKey,
      );
      for (int i = 0; i < lecs.length; i++) {
        final lec = lecs[i];
        final status = (lec.subjectId == web.id && daysAgo.isEven)
            ? AttendanceStatus.absent
            : AttendanceStatus.present;
        await repository.markAttendance(lectureId: lec.id, status: status);
      }
    }

    await repository.ensureDailyLecturesFromActiveTimetable(
      semesterId: semId,
      dateKey: _selectedDateKey,
    );
    await _reloadAll();
    notifyListeners();
  }
}
