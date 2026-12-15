import '../utils/json_parsers.dart';

/// Daily shift-aware teacher attendance record backed by `public.teacher_attendance`.
class TeacherAttendanceRecord {
  final String id;
  final String teacherId;
  final String teacherName;
  final String? halaqahId;
  final String? halaqahName;
  final DateTime sessionDate;
  final String shift; // 'morning' | 'afternoon'
  final DateTime checkedInAt;
  final String status; // 'pending' | 'present' | 'late' | 'absent' | 'excused' | 'rejected'
  final String? notes;
  final String? reviewedBy;
  final String? reviewedByName;
  final DateTime? reviewedAt;

  const TeacherAttendanceRecord({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    this.halaqahId,
    this.halaqahName,
    required this.sessionDate,
    this.shift = 'morning',
    required this.checkedInAt,
    this.status = 'pending',
    this.notes,
    this.reviewedBy,
    this.reviewedByName,
    this.reviewedAt,
  });

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isPresent => status.toLowerCase() == 'present';
  bool get isLate => status.toLowerCase() == 'late';
  bool get isAbsent => status.toLowerCase() == 'absent';
  bool get isExcused => status.toLowerCase() == 'excused';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isAfternoon => shift.toLowerCase() == 'afternoon';
  bool get isCountedPresent => isPresent || isLate;

  String get sessionDateKey => sessionDate.toIso8601String().substring(0, 10);

  factory TeacherAttendanceRecord.fromJson(Map<String, dynamic> json) {
    final teacherObj = JsonParsers.asMap(json['teacher']);
    final halaqahObj = JsonParsers.asMap(json['halaqah']);
    final shiftRaw =
        (JsonParsers.asNullableString(json['shift']) ?? 'morning').toLowerCase();
    return TeacherAttendanceRecord(
      id: JsonParsers.asString(json['id']),
      teacherId: JsonParsers.asString(json['teacher_id']),
      teacherName: JsonParsers.asNullableString(json['teacher_name']) ??
          JsonParsers.asNullableString(teacherObj?['full_name']) ??
          'Ustaz',
      halaqahId: JsonParsers.asNullableString(json['halaqah_id']),
      halaqahName: JsonParsers.asNullableString(json['halaqah_name']) ??
          JsonParsers.asNullableString(halaqahObj?['name']),
      sessionDate: JsonParsers.asDateTime(json['session_date']),
      shift: shiftRaw == 'afternoon' ? 'afternoon' : 'morning',
      checkedInAt: JsonParsers.asDateTime(json['checked_in_at']),
      status:
          (JsonParsers.asNullableString(json['status']) ?? 'pending').toLowerCase(),
      notes: JsonParsers.asNullableString(json['notes']),
      reviewedBy: JsonParsers.asNullableString(json['reviewed_by']),
      reviewedByName: JsonParsers.asNullableString(json['reviewed_by_name']),
      reviewedAt: JsonParsers.asNullableDateTime(json['reviewed_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'teacher_name': teacherName,
      'halaqah_id': halaqahId,
      'halaqah_name': halaqahName,
      'session_date': sessionDateKey,
      'shift': shift,
      'checked_in_at': checkedInAt.toUtc().toIso8601String(),
      'status': status,
      'notes': notes,
      'reviewed_by': reviewedBy,
      'reviewed_by_name': reviewedByName,
      'reviewed_at': reviewedAt?.toUtc().toIso8601String(),
    };
  }

  TeacherAttendanceRecord copyWith({
    String? halaqahId,
    String? halaqahName,
    String? status,
    String? notes,
    String? reviewedBy,
    String? reviewedByName,
    DateTime? reviewedAt,
  }) {
    return TeacherAttendanceRecord(
      id: id,
      teacherId: teacherId,
      teacherName: teacherName,
      halaqahId: halaqahId ?? this.halaqahId,
      halaqahName: halaqahName ?? this.halaqahName,
      sessionDate: sessionDate,
      shift: shift,
      checkedInAt: checkedInAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedByName: reviewedByName ?? this.reviewedByName,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }
}

/// Aggregated weekly or monthly performance summary for a single teacher.
class TeacherPerformanceSummary {
  final String teacherId;
  final String teacherName;
  final int totalLogs;
  final int presentCount;
  final int lateCount;
  final int absentCount;
  final int excusedCount;
  final int pendingCount;
  final int rejectedCount;
  final int morningCount;
  final int afternoonCount;
  final int? averageCheckInMinutes;

  const TeacherPerformanceSummary({
    required this.teacherId,
    required this.teacherName,
    required this.totalLogs,
    required this.presentCount,
    required this.lateCount,
    required this.absentCount,
    required this.excusedCount,
    required this.pendingCount,
    required this.rejectedCount,
    required this.morningCount,
    required this.afternoonCount,
    this.averageCheckInMinutes,
  });

  int get reviewedCount =>
      presentCount + lateCount + absentCount + excusedCount + rejectedCount;

  double get attendanceRate {
    final denom = presentCount + lateCount + absentCount + rejectedCount;
    if (denom == 0) return 0.0;
    return ((presentCount + lateCount) / denom) * 100.0;
  }

  String get formattedAverageCheckIn {
    if (averageCheckInMinutes == null) return '—';
    final total = averageCheckInMinutes!;
    final hour24 = (total ~/ 60) % 24;
    final minute = total % 60;
    final suffix = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    return '$hour12:${minute.toString().padLeft(2, '0')} $suffix';
  }
}
