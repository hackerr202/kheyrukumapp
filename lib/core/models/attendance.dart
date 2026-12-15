import '../utils/json_parsers.dart';

class AttendanceRecord {
  final String id;
  final String studentId;
  final String studentName;
  final String? halaqahId;
  final DateTime date;
  final String status; // 'present', 'absent', 'late', 'excused'
  final String? teacherRemarks;
  final String? markedBy;
  final DateTime recordedAt;
  final DateTime createdAt;

  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    this.halaqahId,
    required this.date,
    required this.status,
    this.teacherRemarks,
    this.markedBy,
    DateTime? recordedAt,
    required this.createdAt,
  }) : recordedAt = recordedAt ?? createdAt;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    final rawDate = json['session_date'] ?? json['date'];
    final created = JsonParsers.asDateTime(json['created_at']);
    final recorded = json['recorded_at'] != null
        ? JsonParsers.asDateTime(json['recorded_at'], created)
        : created;
    return AttendanceRecord(
      id: JsonParsers.asString(json['id']),
      studentId: JsonParsers.asString(json['student_id']),
      studentName: JsonParsers.asNullableString(json['student_name']) ?? 'Student',
      halaqahId: JsonParsers.asNullableString(json['halaqah_id']),
      date: JsonParsers.asDateTime(rawDate),
      status: JsonParsers.asNullableString(json['status']) ?? 'present',
      teacherRemarks: JsonParsers.asNullableString(
        json['remarks'] ?? json['teacher_remarks'],
      ),
      markedBy: JsonParsers.asNullableString(json['marked_by']),
      recordedAt: recorded,
      createdAt: created,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'student_name': studentName,
      'halaqah_id': halaqahId,
      'date': date.toIso8601String().substring(0, 10),
      'status': status,
      'teacher_remarks': teacherRemarks,
      'marked_by': markedBy,
      'recorded_at': recordedAt.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  /// Formatted local clock time when attendance was logged (e.g. `8:15 AM`).
  String get formattedTime {
    final local = recordedAt.toLocal();
    final h24 = local.hour;
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    final m = local.minute.toString().padLeft(2, '0');
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    return '$h12:$m $suffix';
  }

  bool get isPresent => status.toLowerCase() == 'present';
  bool get isAbsent => status.toLowerCase() == 'absent';
  bool get isLate => status.toLowerCase() == 'late';
  bool get isExcused => status.toLowerCase() == 'excused';
}
