import '../utils/json_parsers.dart';

/// Individual daily Hifz / recitation log recorded in `public.hifz_records`.
class HifzRecord {
  final String id;
  final String studentId;
  final String studentName;
  final String? teacherId;
  final String? teacherName;
  final int juzNumber;
  final int surahNumber;
  final int ayahStart;
  final int ayahEnd;
  final String sessionType; // 'sabaq', 'sabqi', 'manzil'
  final String rating; // 'excellent', 'very_good', 'good', 'needs_revision'
  final int mistakesCount;
  final String? tajweedNotes;
  final DateTime sessionDate;
  final DateTime createdAt;

  const HifzRecord({
    required this.id,
    required this.studentId,
    this.studentName = 'Student',
    this.teacherId,
    this.teacherName,
    this.juzNumber = 30,
    required this.surahNumber,
    this.ayahStart = 1,
    this.ayahEnd = 1,
    this.sessionType = 'sabaq',
    this.rating = 'good',
    this.mistakesCount = 0,
    this.tajweedNotes,
    required this.sessionDate,
    required this.createdAt,
  });

  static String normalizeSessionType(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    if (normalized == 'sabqi' || normalized == 'manzil') {
      return normalized;
    }
    return 'sabaq';
  }

  static String normalizeRating(String? raw) {
    final normalized =
        raw?.trim().toLowerCase().replaceAll(' ', '_') ?? 'good';
    if (normalized == 'excellent' ||
        normalized == 'very_good' ||
        normalized == 'good' ||
        normalized == 'needs_revision') {
      return normalized;
    }
    return 'good';
  }

  /// Display-friendly label compatible with `AppLocalizations.localizedTajweedRating`.
  String get ratingLabel {
    return switch (normalizeRating(rating)) {
      'excellent' => 'Excellent',
      'very_good' => 'Very Good',
      'needs_revision' => 'Needs Revision',
      _ => 'Good',
    };
  }

  factory HifzRecord.fromJson(Map<String, dynamic> json) {
    final studentObj = JsonParsers.asMap(json['students']);
    final profObj = JsonParsers.asMap(json['profiles']);
    return HifzRecord(
      id: JsonParsers.asString(json['id']),
      studentId: JsonParsers.asString(json['student_id']),
      studentName: JsonParsers.asNullableString(json['student_name']) ??
          JsonParsers.asNullableString(studentObj?['full_name']) ??
          'Student',
      teacherId: JsonParsers.asNullableString(json['teacher_id']),
      teacherName: JsonParsers.asNullableString(json['teacher_name']) ??
          JsonParsers.asNullableString(profObj?['full_name']),
      juzNumber: JsonParsers.asInt(json['juz_number'], 30).clamp(1, 30),
      surahNumber: JsonParsers.asInt(json['surah_number'], 78).clamp(1, 114),
      ayahStart: JsonParsers.asInt(json['ayah_start'], 1).clamp(1, 286),
      ayahEnd: JsonParsers.asInt(json['ayah_end'], 1).clamp(1, 286),
      sessionType: normalizeSessionType(
        JsonParsers.asNullableString(json['session_type']),
      ),
      rating: normalizeRating(JsonParsers.asNullableString(json['rating'])),
      mistakesCount: JsonParsers.asInt(json['mistakes_count'], 0),
      tajweedNotes: JsonParsers.asNullableString(json['tajweed_notes']),
      sessionDate: JsonParsers.asDateTime(json['session_date']),
      createdAt: JsonParsers.asDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'student_name': studentName,
      'teacher_id': teacherId,
      'teacher_name': teacherName,
      'juz_number': juzNumber,
      'surah_number': surahNumber,
      'ayah_start': ayahStart,
      'ayah_end': ayahEnd,
      'session_type': sessionType,
      'rating': rating,
      'mistakes_count': mistakesCount,
      'tajweed_notes': tajweedNotes,
      'session_date': sessionDate.toIso8601String().substring(0, 10),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
