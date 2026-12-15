import '../utils/json_parsers.dart';

/// Class (Halaqah) model representing a memorization and Tajweed class.
class Halaqah {
  final String id;
  final String name;
  final String? teacherId;
  final String teacherName;
  final String shift; // 'morning' | 'afternoon'
  final String schedule;
  final String description;
  final int studentCount;
  final DateTime createdAt;

  const Halaqah({
    required this.id,
    required this.name,
    this.teacherId,
    this.teacherName = 'Unassigned',
    this.shift = 'morning',
    this.schedule = 'Daily Recitation Session',
    this.description = '',
    this.studentCount = 0,
    required this.createdAt,
  });

  bool get isAfternoon => shift.toLowerCase() == 'afternoon';

  static String normalizeShift(String? raw) {
    final lower = raw?.trim().toLowerCase() ?? '';
    return lower == 'afternoon' ? 'afternoon' : 'morning';
  }

  factory Halaqah.fromJson(Map<String, dynamic> json) {
    final profileMap = JsonParsers.asMap(json['profiles']);
    return Halaqah(
      id: JsonParsers.asString(json['id']),
      name: JsonParsers.asNullableString(json['name']) ?? 'Class',
      teacherId: JsonParsers.asNullableString(json['teacher_id']),
      teacherName: JsonParsers.asNullableString(json['teacher_name']) ??
          JsonParsers.asNullableString(profileMap?['full_name']) ??
          'Unassigned',
      shift: normalizeShift(JsonParsers.asNullableString(json['shift'])),
      schedule: JsonParsers.asNullableString(json['schedule']) ??
          'Daily Recitation Session',
      description: JsonParsers.asString(json['description']),
      studentCount: JsonParsers.asInt(json['student_count'], 0),
      createdAt: JsonParsers.asDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (teacherId != null) 'teacher_id': teacherId,
      'teacher_name': teacherName,
      'shift': shift,
      'schedule': schedule,
      'description': description,
      'student_count': studentCount,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Halaqah copyWith({
    String? id,
    String? name,
    String? teacherId,
    bool clearTeacher = false,
    String? teacherName,
    String? shift,
    String? schedule,
    String? description,
    int? studentCount,
    DateTime? createdAt,
  }) {
    return Halaqah(
      id: id ?? this.id,
      name: name ?? this.name,
      teacherId: clearTeacher ? null : (teacherId ?? this.teacherId),
      teacherName: teacherName ?? this.teacherName,
      shift: shift != null ? normalizeShift(shift) : this.shift,
      schedule: schedule ?? this.schedule,
      description: description ?? this.description,
      studentCount: studentCount ?? this.studentCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
