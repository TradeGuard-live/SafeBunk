import 'dart:convert';

import 'enums.dart';

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String institution;
  final String? firebaseUid;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    required this.id,
    required this.name,
    this.email = '',
    this.institution = '',
    this.firebaseUid,
    required this.createdAt,
    required this.updatedAt,
  });

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? institution,
    String? firebaseUid,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      institution: institution ?? this.institution,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'institution': institution,
        'firebase_uid': firebaseUid,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? 'Student',
        email: (map['email'] as String?) ?? '',
        institution: (map['institution'] as String?) ?? '',
        firebaseUid: map['firebase_uid'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class Semester {
  final String id;
  final String userId;
  final String name;
  final String startDate; // YYYY-MM-DD
  final String endDate; // YYYY-MM-DD
  final bool isActive;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Semester({
    required this.id,
    required this.userId,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.isActive = false,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Semester copyWith({
    String? id,
    String? userId,
    String? name,
    String? startDate,
    String? endDate,
    bool? isActive,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Semester(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'start_date': startDate,
        'end_date': endDate,
        'is_active': isActive ? 1 : 0,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Semester.fromMap(Map<String, dynamic> map) => Semester(
        id: map['id'] as String,
        userId: map['user_id'] as String,
        name: map['name'] as String,
        startDate: map['start_date'] as String,
        endDate: map['end_date'] as String,
        isActive: (map['is_active'] as int? ?? 0) == 1,
        isArchived: (map['is_archived'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class Subject {
  final String id;
  final String semesterId;
  final String name;
  final String shortName;
  final int colorValue;
  final double? targetPercentage; // null => uses global default
  final String description;
  final int sortOrder;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Subject({
    required this.id,
    required this.semesterId,
    required this.name,
    required this.shortName,
    required this.colorValue,
    this.targetPercentage,
    this.description = '',
    this.sortOrder = 0,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Subject copyWith({
    String? id,
    String? semesterId,
    String? name,
    String? shortName,
    int? colorValue,
    double? targetPercentage,
    bool clearTargetPercentage = false,
    String? description,
    int? sortOrder,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subject(
      id: id ?? this.id,
      semesterId: semesterId ?? this.semesterId,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      colorValue: colorValue ?? this.colorValue,
      targetPercentage: clearTargetPercentage
          ? null
          : (targetPercentage ?? this.targetPercentage),
      description: description ?? this.description,
      sortOrder: sortOrder ?? this.sortOrder,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'semester_id': semesterId,
        'name': name,
        'short_name': shortName,
        'color_value': colorValue,
        'target_percentage': targetPercentage,
        'description': description,
        'sort_order': sortOrder,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Subject.fromMap(Map<String, dynamic> map) => Subject(
        id: map['id'] as String,
        semesterId: map['semester_id'] as String,
        name: map['name'] as String,
        shortName: (map['short_name'] as String?) ?? '',
        colorValue: (map['color_value'] as int?) ?? 0xFF10B981,
        targetPercentage: (map['target_percentage'] as num?)?.toDouble(),
        description: (map['description'] as String?) ?? '',
        sortOrder: (map['sort_order'] as int?) ?? 0,
        isArchived: (map['is_archived'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class Faculty {
  final String id;
  final String name;
  final String shortCode;
  final String email;
  final String department;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Faculty({
    required this.id,
    required this.name,
    required this.shortCode,
    this.email = '',
    this.department = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  Faculty copyWith({
    String? id,
    String? name,
    String? shortCode,
    String? email,
    String? department,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Faculty(
      id: id ?? this.id,
      name: name ?? this.name,
      shortCode: shortCode ?? this.shortCode,
      email: email ?? this.email,
      department: department ?? this.department,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'short_code': shortCode,
        'email': email,
        'department': department,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Faculty.fromMap(Map<String, dynamic> map) => Faculty(
        id: map['id'] as String,
        name: map['name'] as String,
        shortCode: (map['short_code'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        department: (map['department'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class SubjectFaculty {
  final String id;
  final String subjectId;
  final String facultyId;
  final LectureType role;
  final String labName;
  final String roomNumber;
  final double? targetPercentage;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SubjectFaculty({
    required this.id,
    required this.subjectId,
    required this.facultyId,
    this.role = LectureType.theory,
    this.labName = '',
    this.roomNumber = '',
    this.targetPercentage,
    required this.createdAt,
    required this.updatedAt,
  });

  SubjectFaculty copyWith({
    String? id,
    String? subjectId,
    String? facultyId,
    LectureType? role,
    String? labName,
    String? roomNumber,
    double? targetPercentage,
    bool clearTargetPercentage = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SubjectFaculty(
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      facultyId: facultyId ?? this.facultyId,
      role: role ?? this.role,
      labName: labName ?? this.labName,
      roomNumber: roomNumber ?? this.roomNumber,
      targetPercentage: clearTargetPercentage
          ? null
          : (targetPercentage ?? this.targetPercentage),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'subject_id': subjectId,
        'faculty_id': facultyId,
        'role': role.value,
        'lab_name': labName,
        'room_number': roomNumber,
        'target_percentage': targetPercentage,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory SubjectFaculty.fromMap(Map<String, dynamic> map) => SubjectFaculty(
        id: map['id'] as String,
        subjectId: map['subject_id'] as String,
        facultyId: map['faculty_id'] as String,
        role: LectureType.fromString(map['role'] as String?),
        labName: (map['lab_name'] as String?) ?? '',
        roomNumber: (map['room_number'] as String?) ?? '',
        targetPercentage: (map['target_percentage'] as num?)?.toDouble(),
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class Timetable {
  final String id;
  final String semesterId;
  final String name;
  final int version;
  final String description;
  final bool isActive;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Timetable({
    required this.id,
    required this.semesterId,
    required this.name,
    this.version = 1,
    this.description = '',
    this.isActive = false,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Timetable copyWith({
    String? id,
    String? semesterId,
    String? name,
    int? version,
    String? description,
    bool? isActive,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Timetable(
      id: id ?? this.id,
      semesterId: semesterId ?? this.semesterId,
      name: name ?? this.name,
      version: version ?? this.version,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'semester_id': semesterId,
        'name': name,
        'version': version,
        'description': description,
        'is_active': isActive ? 1 : 0,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Timetable.fromMap(Map<String, dynamic> map) => Timetable(
        id: map['id'] as String,
        semesterId: map['semester_id'] as String,
        name: map['name'] as String,
        version: (map['version'] as int?) ?? 1,
        description: (map['description'] as String?) ?? '',
        isActive: (map['is_active'] as int? ?? 0) == 1,
        isArchived: (map['is_archived'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class TimetableEntry {
  final String id;
  final String timetableId;
  final int dayOfWeek; // 1 = Monday .. 7 = Sunday
  final TimetableEntryType entryType;
  final String? subjectId;
  final String? subjectFacultyId;
  final String titleOverride;
  final int startTimeMinutes; // minutes from midnight (0..1439)
  final int endTimeMinutes;
  final String roomNumber;
  final String description;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TimetableEntry({
    required this.id,
    required this.timetableId,
    required this.dayOfWeek,
    required this.entryType,
    this.subjectId,
    this.subjectFacultyId,
    this.titleOverride = '',
    required this.startTimeMinutes,
    required this.endTimeMinutes,
    this.roomNumber = '',
    this.description = '',
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool overlapsWith(TimetableEntry other) {
    if (dayOfWeek != other.dayOfWeek || id == other.id) return false;
    return startTimeMinutes < other.endTimeMinutes &&
        other.startTimeMinutes < endTimeMinutes;
  }

  int get durationMinutes => endTimeMinutes - startTimeMinutes;

  TimetableEntry copyWith({
    String? id,
    String? timetableId,
    int? dayOfWeek,
    TimetableEntryType? entryType,
    String? subjectId,
    bool clearSubject = false,
    String? subjectFacultyId,
    bool clearSubjectFaculty = false,
    String? titleOverride,
    int? startTimeMinutes,
    int? endTimeMinutes,
    String? roomNumber,
    String? description,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TimetableEntry(
      id: id ?? this.id,
      timetableId: timetableId ?? this.timetableId,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      entryType: entryType ?? this.entryType,
      subjectId: clearSubject ? null : (subjectId ?? this.subjectId),
      subjectFacultyId: clearSubjectFaculty
          ? null
          : (subjectFacultyId ?? this.subjectFacultyId),
      titleOverride: titleOverride ?? this.titleOverride,
      startTimeMinutes: startTimeMinutes ?? this.startTimeMinutes,
      endTimeMinutes: endTimeMinutes ?? this.endTimeMinutes,
      roomNumber: roomNumber ?? this.roomNumber,
      description: description ?? this.description,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'timetable_id': timetableId,
        'day_of_week': dayOfWeek,
        'entry_type': entryType.value,
        'subject_id': subjectId,
        'subject_faculty_id': subjectFacultyId,
        'title_override': titleOverride,
        'start_time_minutes': startTimeMinutes,
        'end_time_minutes': endTimeMinutes,
        'room_number': roomNumber,
        'description': description,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory TimetableEntry.fromMap(Map<String, dynamic> map) => TimetableEntry(
        id: map['id'] as String,
        timetableId: map['timetable_id'] as String,
        dayOfWeek: map['day_of_week'] as int,
        entryType: TimetableEntryType.fromString(map['entry_type'] as String?),
        subjectId: map['subject_id'] as String?,
        subjectFacultyId: map['subject_faculty_id'] as String?,
        titleOverride: (map['title_override'] as String?) ?? '',
        startTimeMinutes: map['start_time_minutes'] as int,
        endTimeMinutes: map['end_time_minutes'] as int,
        roomNumber: (map['room_number'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        sortOrder: (map['sort_order'] as int?) ?? 0,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class Lecture {
  final String id;
  final String semesterId;
  final String subjectId;
  final String? subjectFacultyId;
  final String? timetableId;
  final String? timetableEntryId;
  final String date; // YYYY-MM-DD
  final int startTimeMinutes;
  final int endTimeMinutes;
  final int lectureNumber;
  final LectureType type;
  final String roomNumber;
  final String subjectNameSnapshot;
  final String facultyNameSnapshot;
  final String topic;
  final bool isRescheduled;
  final bool isExtra;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Lecture({
    required this.id,
    required this.semesterId,
    required this.subjectId,
    this.subjectFacultyId,
    this.timetableId,
    this.timetableEntryId,
    required this.date,
    required this.startTimeMinutes,
    required this.endTimeMinutes,
    required this.lectureNumber,
    this.type = LectureType.theory,
    this.roomNumber = '',
    this.subjectNameSnapshot = '',
    this.facultyNameSnapshot = '',
    this.topic = '',
    this.isRescheduled = false,
    this.isExtra = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Lecture copyWith({
    String? id,
    String? semesterId,
    String? subjectId,
    String? subjectFacultyId,
    String? timetableId,
    String? timetableEntryId,
    String? date,
    int? startTimeMinutes,
    int? endTimeMinutes,
    int? lectureNumber,
    LectureType? type,
    String? roomNumber,
    String? subjectNameSnapshot,
    String? facultyNameSnapshot,
    String? topic,
    bool? isRescheduled,
    bool? isExtra,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Lecture(
      id: id ?? this.id,
      semesterId: semesterId ?? this.semesterId,
      subjectId: subjectId ?? this.subjectId,
      subjectFacultyId: subjectFacultyId ?? this.subjectFacultyId,
      timetableId: timetableId ?? this.timetableId,
      timetableEntryId: timetableEntryId ?? this.timetableEntryId,
      date: date ?? this.date,
      startTimeMinutes: startTimeMinutes ?? this.startTimeMinutes,
      endTimeMinutes: endTimeMinutes ?? this.endTimeMinutes,
      lectureNumber: lectureNumber ?? this.lectureNumber,
      type: type ?? this.type,
      roomNumber: roomNumber ?? this.roomNumber,
      subjectNameSnapshot: subjectNameSnapshot ?? this.subjectNameSnapshot,
      facultyNameSnapshot: facultyNameSnapshot ?? this.facultyNameSnapshot,
      topic: topic ?? this.topic,
      isRescheduled: isRescheduled ?? this.isRescheduled,
      isExtra: isExtra ?? this.isExtra,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'semester_id': semesterId,
        'subject_id': subjectId,
        'subject_faculty_id': subjectFacultyId,
        'timetable_id': timetableId,
        'timetable_entry_id': timetableEntryId,
        'date': date,
        'start_time_minutes': startTimeMinutes,
        'end_time_minutes': endTimeMinutes,
        'lecture_number': lectureNumber,
        'type': type.value,
        'room_number': roomNumber,
        'subject_name_snapshot': subjectNameSnapshot,
        'faculty_name_snapshot': facultyNameSnapshot,
        'topic': topic,
        'is_rescheduled': isRescheduled ? 1 : 0,
        'is_extra': isExtra ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Lecture.fromMap(Map<String, dynamic> map) => Lecture(
        id: map['id'] as String,
        semesterId: map['semester_id'] as String,
        subjectId: map['subject_id'] as String,
        subjectFacultyId: map['subject_faculty_id'] as String?,
        timetableId: map['timetable_id'] as String?,
        timetableEntryId: map['timetable_entry_id'] as String?,
        date: map['date'] as String,
        startTimeMinutes: map['start_time_minutes'] as int,
        endTimeMinutes: map['end_time_minutes'] as int,
        lectureNumber: (map['lecture_number'] as int?) ?? 1,
        type: LectureType.fromString(map['type'] as String?),
        roomNumber: (map['room_number'] as String?) ?? '',
        subjectNameSnapshot: (map['subject_name_snapshot'] as String?) ?? '',
        facultyNameSnapshot: (map['faculty_name_snapshot'] as String?) ?? '',
        topic: (map['topic'] as String?) ?? '',
        isRescheduled: (map['is_rescheduled'] as int? ?? 0) == 1,
        isExtra: (map['is_extra'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class AttendanceRecord {
  final String id;
  final String lectureId;
  final AttendanceStatus status;
  final DateTime markedAt;
  final String remarks;
  final DateTime updatedAt;

  const AttendanceRecord({
    required this.id,
    required this.lectureId,
    required this.status,
    required this.markedAt,
    this.remarks = '',
    required this.updatedAt,
  });

  AttendanceRecord copyWith({
    String? id,
    String? lectureId,
    AttendanceStatus? status,
    DateTime? markedAt,
    String? remarks,
    DateTime? updatedAt,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      lectureId: lectureId ?? this.lectureId,
      status: status ?? this.status,
      markedAt: markedAt ?? this.markedAt,
      remarks: remarks ?? this.remarks,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'lecture_id': lectureId,
        'status': status.value,
        'marked_at': markedAt.toIso8601String(),
        'remarks': remarks,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) =>
      AttendanceRecord(
        id: map['id'] as String,
        lectureId: map['lecture_id'] as String,
        status: AttendanceStatus.fromString(map['status'] as String?),
        markedAt: DateTime.parse(map['marked_at'] as String),
        remarks: (map['remarks'] as String?) ?? '',
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class NoteBlock {
  final String id;
  final NoteBlockType type;
  final String text;
  final bool isHighlighted;

  const NoteBlock({
    required this.id,
    this.type = NoteBlockType.paragraph,
    this.text = '',
    this.isHighlighted = false,
  });

  NoteBlock copyWith({
    String? id,
    NoteBlockType? type,
    String? text,
    bool? isHighlighted,
  }) {
    return NoteBlock(
      id: id ?? this.id,
      type: type ?? this.type,
      text: text ?? this.text,
      isHighlighted: isHighlighted ?? this.isHighlighted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.value,
        'text': text,
        'isHighlighted': isHighlighted,
      };

  factory NoteBlock.fromJson(Map<String, dynamic> json) => NoteBlock(
        id: (json['id'] as String?) ?? '',
        type: NoteBlockType.fromString(json['type'] as String?),
        text: (json['text'] as String?) ?? '',
        isHighlighted: (json['isHighlighted'] as bool?) ?? false,
      );
}

class NoteAttachment {
  final String id;
  final String name;
  final String path;
  final String mimeType;
  final bool isImage;
  final int sizeBytes;

  const NoteAttachment({
    required this.id,
    required this.name,
    required this.path,
    this.mimeType = 'application/octet-stream',
    this.isImage = false,
    this.sizeBytes = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'mimeType': mimeType,
        'isImage': isImage,
        'sizeBytes': sizeBytes,
      };

  factory NoteAttachment.fromJson(Map<String, dynamic> json) => NoteAttachment(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        path: (json['path'] as String?) ?? '',
        mimeType: (json['mimeType'] as String?) ?? 'application/octet-stream',
        isImage: (json['isImage'] as bool?) ?? false,
        sizeBytes: (json['sizeBytes'] as int?) ?? 0,
      );
}

class LectureNote {
  final String id;
  final String lectureId;
  final String subjectId;
  final String? subjectFacultyId;
  final String title;
  final List<NoteBlock> blocks;
  final String plainText;
  final List<NoteAttachment> attachments;
  final bool isImportant;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LectureNote({
    required this.id,
    required this.lectureId,
    required this.subjectId,
    this.subjectFacultyId,
    required this.title,
    this.blocks = const [],
    this.plainText = '',
    this.attachments = const [],
    this.isImportant = false,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  static String computePlainText(List<NoteBlock> blocks) {
    return blocks
        .map((b) => b.text.trim())
        .where((t) => t.isNotEmpty)
        .join('\n');
  }

  LectureNote copyWith({
    String? id,
    String? lectureId,
    String? subjectId,
    String? subjectFacultyId,
    String? title,
    List<NoteBlock>? blocks,
    String? plainText,
    List<NoteAttachment>? attachments,
    bool? isImportant,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final nextBlocks = blocks ?? this.blocks;
    return LectureNote(
      id: id ?? this.id,
      lectureId: lectureId ?? this.lectureId,
      subjectId: subjectId ?? this.subjectId,
      subjectFacultyId: subjectFacultyId ?? this.subjectFacultyId,
      title: title ?? this.title,
      blocks: nextBlocks,
      plainText: plainText ?? computePlainText(nextBlocks),
      attachments: attachments ?? this.attachments,
      isImportant: isImportant ?? this.isImportant,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'lecture_id': lectureId,
        'subject_id': subjectId,
        'subject_faculty_id': subjectFacultyId,
        'title': title,
        'blocks_json': jsonEncode(blocks.map((b) => b.toJson()).toList()),
        'plain_text': plainText,
        'attachments_json':
            jsonEncode(attachments.map((a) => a.toJson()).toList()),
        'is_important': isImportant ? 1 : 0,
        'is_favorite': isFavorite ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory LectureNote.fromMap(Map<String, dynamic> map) {
    final blocksRaw = jsonDecode((map['blocks_json'] as String?) ?? '[]')
        as List<dynamic>;
    final attachRaw = jsonDecode((map['attachments_json'] as String?) ?? '[]')
        as List<dynamic>;
    return LectureNote(
      id: map['id'] as String,
      lectureId: map['lecture_id'] as String,
      subjectId: map['subject_id'] as String,
      subjectFacultyId: map['subject_faculty_id'] as String?,
      title: (map['title'] as String?) ?? '',
      blocks: blocksRaw
          .map((e) => NoteBlock.fromJson(e as Map<String, dynamic>))
          .toList(),
      plainText: (map['plain_text'] as String?) ?? '',
      attachments: attachRaw
          .map((e) => NoteAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
      isImportant: (map['is_important'] as int? ?? 0) == 1,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

class NotificationSettings {
  final String id;
  final bool masterEnabled;
  final NotificationPersonality personality;
  final Map<NotificationCategory, bool> categoryEnabled;
  final int reminderMinutesBefore;
  final int dailyDigestMinutes; // default 07:45 = 465
  final int endOfDaySummaryMinutes; // default 20:00 = 1200
  final bool quietHoursEnabled;
  final int quietStartMinutes; // default 22:30 = 1350
  final int quietEndMinutes; // default 07:00 = 420
  final bool soundEnabled;
  final bool vibrationEnabled;
  final int maxDailyNotifications;
  final DateTime updatedAt;

  const NotificationSettings({
    this.id = 'default',
    this.masterEnabled = true,
    this.personality = NotificationPersonality.sarcastic,
    required this.categoryEnabled,
    this.reminderMinutesBefore = 15,
    this.dailyDigestMinutes = 465,
    this.endOfDaySummaryMinutes = 1200,
    this.quietHoursEnabled = true,
    this.quietStartMinutes = 1350,
    this.quietEndMinutes = 420,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.maxDailyNotifications = 8,
    required this.updatedAt,
  });

  factory NotificationSettings.defaults() {
    return NotificationSettings(
      categoryEnabled: {
        for (final cat in NotificationCategory.values) cat: true,
      },
      updatedAt: DateTime.now(),
    );
  }

  bool isCategoryEnabled(NotificationCategory category) {
    return masterEnabled && (categoryEnabled[category] ?? true);
  }

  NotificationSettings copyWith({
    String? id,
    bool? masterEnabled,
    NotificationPersonality? personality,
    Map<NotificationCategory, bool>? categoryEnabled,
    int? reminderMinutesBefore,
    int? dailyDigestMinutes,
    int? endOfDaySummaryMinutes,
    bool? quietHoursEnabled,
    int? quietStartMinutes,
    int? quietEndMinutes,
    bool? soundEnabled,
    bool? vibrationEnabled,
    int? maxDailyNotifications,
    DateTime? updatedAt,
  }) {
    return NotificationSettings(
      id: id ?? this.id,
      masterEnabled: masterEnabled ?? this.masterEnabled,
      personality: personality ?? this.personality,
      categoryEnabled: categoryEnabled ?? Map.of(this.categoryEnabled),
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      dailyDigestMinutes: dailyDigestMinutes ?? this.dailyDigestMinutes,
      endOfDaySummaryMinutes:
          endOfDaySummaryMinutes ?? this.endOfDaySummaryMinutes,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartMinutes: quietStartMinutes ?? this.quietStartMinutes,
      quietEndMinutes: quietEndMinutes ?? this.quietEndMinutes,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      maxDailyNotifications:
          maxDailyNotifications ?? this.maxDailyNotifications,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'master_enabled': masterEnabled ? 1 : 0,
        'personality': personality.value,
        'categories_json': jsonEncode({
          for (final entry in categoryEnabled.entries)
            entry.key.value: entry.value,
        }),
        'reminder_minutes_before': reminderMinutesBefore,
        'daily_digest_minutes': dailyDigestMinutes,
        'end_of_day_summary_minutes': endOfDaySummaryMinutes,
        'quiet_hours_enabled': quietHoursEnabled ? 1 : 0,
        'quiet_start_minutes': quietStartMinutes,
        'quiet_end_minutes': quietEndMinutes,
        'sound_enabled': soundEnabled ? 1 : 0,
        'vibration_enabled': vibrationEnabled ? 1 : 0,
        'max_daily_notifications': maxDailyNotifications,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory NotificationSettings.fromMap(Map<String, dynamic> map) {
    final decoded =
        jsonDecode((map['categories_json'] as String?) ?? '{}') as Map<String, dynamic>;
    final categoryMap = <NotificationCategory, bool>{
      for (final cat in NotificationCategory.values)
        cat: (decoded[cat.value] as bool?) ?? true,
    };
    return NotificationSettings(
      id: (map['id'] as String?) ?? 'default',
      masterEnabled: (map['master_enabled'] as int? ?? 1) == 1,
      personality: NotificationPersonality.fromString(
          map['personality'] as String?),
      categoryEnabled: categoryMap,
      reminderMinutesBefore: (map['reminder_minutes_before'] as int?) ?? 15,
      dailyDigestMinutes: (map['daily_digest_minutes'] as int?) ?? 465,
      endOfDaySummaryMinutes:
          (map['end_of_day_summary_minutes'] as int?) ?? 1200,
      quietHoursEnabled: (map['quiet_hours_enabled'] as int? ?? 1) == 1,
      quietStartMinutes: (map['quiet_start_minutes'] as int?) ?? 1350,
      quietEndMinutes: (map['quiet_end_minutes'] as int?) ?? 420,
      soundEnabled: (map['sound_enabled'] as int? ?? 1) == 1,
      vibrationEnabled: (map['vibration_enabled'] as int? ?? 1) == 1,
      maxDailyNotifications: (map['max_daily_notifications'] as int?) ?? 8,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

class AppSettings {
  final String id;
  final SafeBunkThemeId themeId;
  final double defaultTargetPercentage;
  final TheoryCalculationMode theoryMode;
  final LabCalculationMode labMode;
  final String? activeSemesterId;
  final bool autoGenerateDailyLectures;
  final bool autoSyncEnabled;
  final DateTime? lastBackupAt;
  final DateTime? lastSyncAt;
  final DateTime updatedAt;

  const AppSettings({
    this.id = 'default',
    this.themeId = SafeBunkThemeId.mintDefault,
    this.defaultTargetPercentage = 75.0,
    this.theoryMode = TheoryCalculationMode.both,
    this.labMode = LabCalculationMode.both,
    this.activeSemesterId,
    this.autoGenerateDailyLectures = true,
    this.autoSyncEnabled = false,
    this.lastBackupAt,
    this.lastSyncAt,
    required this.updatedAt,
  });

  factory AppSettings.defaults() => AppSettings(updatedAt: DateTime.now());

  AppSettings copyWith({
    String? id,
    SafeBunkThemeId? themeId,
    double? defaultTargetPercentage,
    TheoryCalculationMode? theoryMode,
    LabCalculationMode? labMode,
    String? activeSemesterId,
    bool clearActiveSemester = false,
    bool? autoGenerateDailyLectures,
    bool? autoSyncEnabled,
    DateTime? lastBackupAt,
    DateTime? lastSyncAt,
    DateTime? updatedAt,
  }) {
    return AppSettings(
      id: id ?? this.id,
      themeId: themeId ?? this.themeId,
      defaultTargetPercentage:
          defaultTargetPercentage ?? this.defaultTargetPercentage,
      theoryMode: theoryMode ?? this.theoryMode,
      labMode: labMode ?? this.labMode,
      activeSemesterId: clearActiveSemester
          ? null
          : (activeSemesterId ?? this.activeSemesterId),
      autoGenerateDailyLectures:
          autoGenerateDailyLectures ?? this.autoGenerateDailyLectures,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'theme_id': themeId.value,
        'default_target_percentage': defaultTargetPercentage,
        'theory_mode': theoryMode.value,
        'lab_mode': labMode.value,
        'active_semester_id': activeSemesterId,
        'auto_generate_daily_lectures': autoGenerateDailyLectures ? 1 : 0,
        'auto_sync_enabled': autoSyncEnabled ? 1 : 0,
        'last_backup_at': lastBackupAt?.toIso8601String(),
        'last_sync_at': lastSyncAt?.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory AppSettings.fromMap(Map<String, dynamic> map) => AppSettings(
        id: (map['id'] as String?) ?? 'default',
        themeId: SafeBunkThemeId.fromString(map['theme_id'] as String?),
        defaultTargetPercentage:
            (map['default_target_percentage'] as num?)?.toDouble() ?? 75.0,
        theoryMode:
            TheoryCalculationMode.fromString(map['theory_mode'] as String?),
        labMode: LabCalculationMode.fromString(map['lab_mode'] as String?),
        activeSemesterId: map['active_semester_id'] as String?,
        autoGenerateDailyLectures:
            (map['auto_generate_daily_lectures'] as int? ?? 1) == 1,
        autoSyncEnabled: (map['auto_sync_enabled'] as int? ?? 0) == 1,
        lastBackupAt: map['last_backup_at'] != null
            ? DateTime.parse(map['last_backup_at'] as String)
            : null,
        lastSyncAt: map['last_sync_at'] != null
            ? DateTime.parse(map['last_sync_at'] as String)
            : null,
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}
