import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/attendance.dart';
import '../models/hifz_record.dart';
import '../models/student.dart';
import '../models/weekly_report.dart';
import '../utils/json_parsers.dart';
import '../utils/surah_names.dart';
import '../utils/uuid_v4.dart';
import 'auth_session_service.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';
import 'offline_sync_service.dart';
import 'push_notification_service.dart';
import 'supabase_service.dart';

/// Service managing student profiles, parent-student links, daily attendance,
/// and weekly Quran progress reports synced with Supabase and user-scoped offline caches.
class StudentService {
  StudentService._();

  static final StudentService instance = StudentService._();

  final List<Student> _students = [];
  final Map<String, List<AttendanceRecord>> _attendanceMap = {};
  final Map<String, List<WeeklyReport>> _weeklyReportsMap = {};
  final Map<String, List<HifzRecord>> _hifzLogsMap = {};
  final List<Map<String, String>> _cachedRegisteredParents = [];
  bool _cacheLoaded = false;

  RealtimeChannel? _attendanceRealtimeChannel;
  RealtimeChannel? _reportsRealtimeChannel;
  RealtimeChannel? _hifzRealtimeChannel;
  Timer? _attRealtimeDebounce;
  Timer? _repRealtimeDebounce;
  Timer? _hifzRealtimeDebounce;

  final StreamController<List<Student>> _studentsController =
      StreamController<List<Student>>.broadcast();

  final StreamController<Map<String, List<AttendanceRecord>>>
      _attendanceController =
      StreamController<Map<String, List<AttendanceRecord>>>.broadcast();

  final StreamController<Map<String, List<HifzRecord>>> _hifzController =
      StreamController<Map<String, List<HifzRecord>>>.broadcast();

  Stream<List<Student>> get studentsStream => _studentsController.stream;
  Stream<Map<String, List<AttendanceRecord>>> get attendanceStream =>
      _attendanceController.stream;
  Stream<Map<String, List<HifzRecord>>> get hifzStream => _hifzController.stream;

  List<Student> get allStudents => List.unmodifiable(_students);

  String get _uid => AuthSessionService.instance.userId.isNotEmpty
      ? AuthSessionService.instance.userId
      : (SupabaseService.instance.currentUser?.id ?? '');

  Future<void> _saveStudentsCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'students',
      _students.map((s) => s.toJson()).toList(),
    );
  }

  Future<void> _saveAttendanceCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    final flat = <Map<String, dynamic>>[];
    for (final list in _attendanceMap.values) {
      for (final rec in list) {
        flat.add(rec.toJson());
      }
    }
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'attendance',
      flat,
    );
  }

  Future<void> _saveReportsCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    final flat = <Map<String, dynamic>>[];
    for (final list in _weeklyReportsMap.values) {
      for (final rep in list) {
        flat.add(rep.toJson());
      }
    }
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'weekly_reports',
      flat,
    );
  }

  Future<void> _saveHifzCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    final flat = <Map<String, dynamic>>[];
    for (final list in _hifzLogsMap.values) {
      for (final rec in list) {
        flat.add(rec.toJson());
      }
    }
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'hifz_records',
      flat,
    );
  }

  Future<void> _saveRegisteredParentsCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'registered_parents',
      _cachedRegisteredParents
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }

  void _applyPendingStudentOverlays() {
    final pending = OfflineSyncService.instance
        .pendingMutationsForEntity(OfflineEntityTypes.student);
    for (final mut in pending) {
      final p = mut.payload;
      final id = p['id']?.toString() ?? mut.id;
      if (id.isEmpty) continue;
      final student = Student(
        id: id,
        fullName: p['full_name']?.toString() ?? 'Student',
        age: JsonParsers.asInt(p['age'], 8),
        gender: Student.normalizeGender(p['gender']?.toString()),
        avatarUrl: p['avatar_url']?.toString(),
        halaqahId: p['halaqah_id']?.toString(),
        halaqahName: p['_halaqah_name']?.toString() ?? 'Assigned Class',
        parentId: p['_parent_id']?.toString(),
        parentName: p['_parent_name']?.toString() ?? 'Parent',
        parentPhone: p['_parent_phone']?.toString() ?? '',
        parentEmail: p['_parent_email']?.toString(),
        city: JsonParsers.asNullableString(p['city']),
        woreda: JsonParsers.asNullableString(p['woreda']),
        educationStatus: JsonParsers.asNullableString(p['education_status']),
        currentJuz: JsonParsers.asInt(p['current_juz'], 30),
        currentSurah: JsonParsers.asInt(p['current_surah'], 78),
        currentAyah: JsonParsers.asInt(p['current_ayah'], 1),
        monthlyFeeStatus: 'pending',
        monthlyFeeAmount: 500.0,
        createdAt: JsonParsers.asDateTime(p['created_at'], mut.createdAt),
      );
      _students.removeWhere((s) => s.id == id);
      _students.insert(0, student);
    }
  }

  void _applyPendingHifzOverlays() {
    final pending = OfflineSyncService.instance
        .pendingMutationsForEntity(OfflineEntityTypes.hifz);
    for (final mut in pending) {
      final p = mut.payload;
      final studentId = p['student_id']?.toString() ?? '';
      final recId = p['id']?.toString() ?? mut.id;
      if (studentId.isEmpty || recId.isEmpty) continue;
      final studentMatches = _students.where((s) => s.id == studentId);
      final student = studentMatches.isNotEmpty ? studentMatches.first : null;
      final rec = HifzRecord(
        id: recId,
        studentId: studentId,
        studentName:
            student?.fullName ?? p['_student_name']?.toString() ?? 'Student',
        teacherId: p['teacher_id']?.toString(),
        teacherName: p['_teacher_name']?.toString() ?? 'Assigned Ustaz',
        juzNumber: JsonParsers.asInt(p['juz_number'], 30).clamp(1, 30),
        surahNumber: JsonParsers.asInt(p['surah_number'], 78).clamp(1, 114),
        ayahStart: JsonParsers.asInt(p['ayah_start'], 1),
        ayahEnd: JsonParsers.asInt(p['ayah_end'], 1),
        sessionType:
            HifzRecord.normalizeSessionType(p['session_type']?.toString()),
        rating: HifzRecord.normalizeRating(p['rating']?.toString()),
        mistakesCount: JsonParsers.asInt(p['mistakes_count'], 0),
        tajweedNotes: p['tajweed_notes']?.toString(),
        sessionDate: JsonParsers.asDateTime(p['session_date'], mut.createdAt),
        createdAt: mut.createdAt.toLocal(),
      );
      final list = _hifzLogsMap.putIfAbsent(studentId, () => []);
      list.removeWhere((r) => r.id == recId);
      list.insert(0, rec);
    }
  }

  void _applyPendingAttendanceOverlays() {
    final pending = OfflineSyncService.instance
        .pendingMutationsForEntity(OfflineEntityTypes.attendance);
    for (final mut in pending) {
      final p = mut.payload;
      final studentId = p['student_id']?.toString() ?? '';
      final dateStr = p['session_date']?.toString() ?? '';
      if (studentId.isEmpty || dateStr.isEmpty) continue;
      final studentMatches = _students.where((s) => s.id == studentId);
      final student = studentMatches.isNotEmpty ? studentMatches.first : null;
      final rec = AttendanceRecord(
        id: p['id']?.toString() ?? mut.id,
        studentId: studentId,
        studentName: student?.fullName ??
            p['_student_name']?.toString() ??
            'Student',
        halaqahId: student?.halaqahId,
        date: JsonParsers.asDateTime(dateStr, mut.createdAt),
        status: p['status']?.toString() ?? 'present',
        teacherRemarks: p['remarks']?.toString(),
        markedBy: p['_marked_by']?.toString(),
        recordedAt: JsonParsers.asDateTime(p['recorded_at'], mut.createdAt.toLocal()),
        createdAt: mut.createdAt.toLocal(),
      );
      final list = _attendanceMap.putIfAbsent(studentId, () => []);
      final existingIdx = list.indexWhere(
        (att) => att.date.toIso8601String().substring(0, 10) == dateStr,
      );
      if (existingIdx != -1) {
        list[existingIdx] = rec;
      } else {
        list.insert(0, rec);
      }
    }
  }

  void _applyPendingReportOverlays() {
    final pending = OfflineSyncService.instance
        .pendingMutationsForEntity(OfflineEntityTypes.weeklyReport);
    for (final mut in pending) {
      final p = mut.payload;
      final studentId = p['student_id']?.toString() ?? '';
      final reportId = p['id']?.toString() ?? mut.id;
      if (studentId.isEmpty || reportId.isEmpty) continue;
      final studentMatches = _students.where((s) => s.id == studentId);
      final student = studentMatches.isNotEmpty ? studentMatches.first : null;
      final report = WeeklyReport(
        id: reportId,
        studentId: studentId,
        studentName: student?.fullName ??
            p['_student_name']?.toString() ??
            'Student',
        weekStartDate: JsonParsers.asDateTime(
          p['week_start_date'],
          mut.createdAt.subtract(const Duration(days: 7)),
        ),
        weekEndDate: JsonParsers.asDateTime(
          p['_week_end_date'],
          mut.createdAt,
        ),
        sabaq: p['sabaq']?.toString() ?? '',
        sabqi: p['sabqi']?.toString() ?? '',
        manzil: p['manzil']?.toString() ?? '',
        daysPresent: JsonParsers.asInt(p['attendance_days'], 0),
        totalDays: 5,
        tajweedRating: p['tajweed_rating']?.toString() ?? 'Good',
        mistakesCount: JsonParsers.asInt(p['mistakes_count'], 0),
        teacherRemarks: p['teacher_remarks']?.toString() ?? '',
        teacherName: p['_teacher_name']?.toString() ?? 'Assigned Ustaz',
        createdAt: mut.createdAt.toLocal(),
      );
      final list = _weeklyReportsMap.putIfAbsent(studentId, () => []);
      list.removeWhere((r) => r.id == reportId);
      list.insert(0, report);
    }
  }

  Future<void> _loadFromCache() async {
    if (_cacheLoaded) return;
    final uid = _uid;
    if (uid.isEmpty) return;
    _cacheLoaded = true;
    try {
      final cachedStudents =
          await LocalStorageService.instance.getUserJsonList(uid, 'students');
      if (cachedStudents.isNotEmpty && _students.isEmpty) {
        _students.clear();
        for (final item in cachedStudents) {
          _students.add(Student.fromJson(item));
        }
      }
      _applyPendingStudentOverlays();
      if (_students.isNotEmpty && !_studentsController.isClosed) {
        _studentsController.add(List.from(_students));
      }

      final cachedAtt =
          await LocalStorageService.instance.getUserJsonList(uid, 'attendance');
      if (cachedAtt.isNotEmpty && _attendanceMap.isEmpty) {
        for (final item in cachedAtt) {
          final rec = AttendanceRecord.fromJson(item);
          _attendanceMap.putIfAbsent(rec.studentId, () => []).add(rec);
        }
      }
      _applyPendingAttendanceOverlays();
      if (_attendanceMap.isNotEmpty && !_attendanceController.isClosed) {
        _attendanceController.add(Map.from(_attendanceMap));
      }

      final cachedReps = await LocalStorageService.instance
          .getUserJsonList(uid, 'weekly_reports');
      if (cachedReps.isNotEmpty && _weeklyReportsMap.isEmpty) {
        for (final item in cachedReps) {
          final rep = WeeklyReport.fromJson(item);
          _weeklyReportsMap.putIfAbsent(rep.studentId, () => []).add(rep);
        }
      }
      _applyPendingReportOverlays();
      if (_weeklyReportsMap.isNotEmpty && !_studentsController.isClosed) {
        _studentsController.add(List.from(_students));
      }

      final cachedHifz = await LocalStorageService.instance
          .getUserJsonList(uid, 'hifz_records');
      if (cachedHifz.isNotEmpty && _hifzLogsMap.isEmpty) {
        for (final item in cachedHifz) {
          final rec = HifzRecord.fromJson(item);
          _hifzLogsMap.putIfAbsent(rec.studentId, () => []).add(rec);
        }
      }
      _applyPendingHifzOverlays();
      if (_hifzLogsMap.isNotEmpty && !_hifzController.isClosed) {
        _hifzController.add(Map.from(_hifzLogsMap));
      }

      final cachedParents = await LocalStorageService.instance
          .getUserJsonList(uid, 'registered_parents');
      if (cachedParents.isNotEmpty && _cachedRegisteredParents.isEmpty) {
        for (final item in cachedParents) {
          _cachedRegisteredParents.add({
            'id': JsonParsers.asString(item['id']),
            'name': JsonParsers.asNullableString(item['name']) ?? 'Parent',
            'phone': JsonParsers.asString(item['phone']),
            'email': JsonParsers.asString(item['email']),
          });
        }
      }
    } catch (e) {
      debugPrint('[StudentService] Cache load error: $e');
    }
  }

  /// Load offline cache first, then refresh authoritative cloud tables & Realtime.
  Future<void> refreshAll() async {
    await _loadFromCache();
    await fetchStudentsFromCloud();
    await fetchAttendanceFromCloud();
    await fetchWeeklyReportsFromCloud();
    await fetchHifzLogsFromCloud();
    await _subscribeRealtime();
  }

  /// Purge in-memory, cached, and Realtime state on sign-out.
  Future<void> clearOnLogout() async {
    final uid = _uid;
    final client = SupabaseService.instance.client;
    _attRealtimeDebounce?.cancel();
    _attRealtimeDebounce = null;
    _repRealtimeDebounce?.cancel();
    _repRealtimeDebounce = null;
    _hifzRealtimeDebounce?.cancel();
    _hifzRealtimeDebounce = null;
    final attCh = _attendanceRealtimeChannel;
    final repCh = _reportsRealtimeChannel;
    final hifzCh = _hifzRealtimeChannel;
    _attendanceRealtimeChannel = null;
    _reportsRealtimeChannel = null;
    _hifzRealtimeChannel = null;

    if (attCh != null) {
      try {
        await client?.removeChannel(attCh);
      } catch (e) {
        debugPrint('[StudentService] remove attendance channel note: $e');
      }
    }
    if (repCh != null) {
      try {
        await client?.removeChannel(repCh);
      } catch (e) {
        debugPrint('[StudentService] remove reports channel note: $e');
      }
    }
    if (hifzCh != null) {
      try {
        await client?.removeChannel(hifzCh);
      } catch (e) {
        debugPrint('[StudentService] remove hifz channel note: $e');
      }
    }

    _students.clear();
    _attendanceMap.clear();
    _weeklyReportsMap.clear();
    _hifzLogsMap.clear();
    _cachedRegisteredParents.clear();
    _cacheLoaded = false;

    if (!_studentsController.isClosed) {
      _studentsController.add([]);
    }
    if (!_attendanceController.isClosed) {
      _attendanceController.add({});
    }
    if (!_hifzController.isClosed) {
      _hifzController.add({});
    }
    if (uid.isNotEmpty) {
      await LocalStorageService.instance.removeUserCache(uid, 'students');
      await LocalStorageService.instance.removeUserCache(uid, 'attendance');
      await LocalStorageService.instance.removeUserCache(uid, 'weekly_reports');
      await LocalStorageService.instance.removeUserCache(uid, 'hifz_records');
      await LocalStorageService.instance
          .removeUserCache(uid, 'registered_parents');
    }
    await LocalStorageService.instance.remove('cached_students');
  }

  void _scheduleAttendanceRefresh() {
    _attRealtimeDebounce?.cancel();
    _attRealtimeDebounce = Timer(const Duration(milliseconds: 1500), () {
      if (SupabaseService.instance.currentUser != null) {
        fetchAttendanceFromCloud();
      }
    });
  }

  void _scheduleReportsRefresh() {
    _repRealtimeDebounce?.cancel();
    _repRealtimeDebounce = Timer(const Duration(milliseconds: 1500), () {
      if (SupabaseService.instance.currentUser != null) {
        fetchWeeklyReportsFromCloud();
      }
    });
  }

  void _scheduleHifzRefresh() {
    _hifzRealtimeDebounce?.cancel();
    _hifzRealtimeDebounce = Timer(const Duration(milliseconds: 1500), () {
      if (SupabaseService.instance.currentUser != null) {
        fetchHifzLogsFromCloud();
        fetchStudentsFromCloud();
      }
    });
  }

  Future<void> _subscribeRealtime() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;

    try {
      final oldAttCh = _attendanceRealtimeChannel;
      _attendanceRealtimeChannel = null;
      if (oldAttCh != null) {
        await client.removeChannel(oldAttCh);
      }
      _attendanceRealtimeChannel = client
          .channel('public:student_attendance')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'student_attendance',
            callback: (payload) async {
              _scheduleAttendanceRefresh();
              final newRow = payload.newRecord;
              if (newRow.isEmpty) return;
              final studentId = newRow['student_id']?.toString() ?? '';
              final status = newRow['status']?.toString() ?? '';
              final remarks = newRow['remarks']?.toString() ?? '';
              final myChildren = getStudentsForParent(
                AuthSessionService.instance.userId,
                parentEmail: AuthSessionService.instance.userEmail,
              );
              final childMatches = myChildren.where((c) => c.id == studentId);
              if (AuthSessionService.instance.isParent &&
                  childMatches.isNotEmpty) {
                final child = childMatches.first;
                PushNotificationService.instance.showNotification(
                  title: 'Daily Attendance: ${status.toUpperCase()}',
                  body:
                      '${child.fullName} was marked ${status.toUpperCase()} in ${child.halaqahName}. ${remarks.isNotEmpty ? "Note: $remarks" : ""}',
                  payload: 'attendance',
                  type: 'attendance',
                );
              }
            },
          )
          .subscribe();

      final oldRepCh = _reportsRealtimeChannel;
      _reportsRealtimeChannel = null;
      if (oldRepCh != null) {
        await client.removeChannel(oldRepCh);
      }
      _reportsRealtimeChannel = client
          .channel('public:weekly_reports')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'weekly_reports',
            callback: (payload) async {
              _scheduleReportsRefresh();
              final newRow = payload.newRecord;
              if (newRow.isEmpty) return;
              final studentId = newRow['student_id']?.toString() ?? '';
              final sabaq = newRow['sabaq']?.toString() ?? '';
              final rating = newRow['tajweed_rating']?.toString() ?? '';
              final myChildren = getStudentsForParent(
                AuthSessionService.instance.userId,
                parentEmail: AuthSessionService.instance.userEmail,
              );
              final childMatches = myChildren.where((c) => c.id == studentId);
              if (AuthSessionService.instance.isParent &&
                  childMatches.isNotEmpty) {
                final child = childMatches.first;
                PushNotificationService.instance.showNotification(
                  title: 'Weekly Quran Progress Report',
                  body: 'Report for ${child.fullName}: $sabaq ($rating)',
                  payload: 'weekly_report',
                  type: 'weekly_report',
                );
              }
            },
          )
          .subscribe();

      final oldHifzCh = _hifzRealtimeChannel;
      _hifzRealtimeChannel = null;
      if (oldHifzCh != null) {
        await client.removeChannel(oldHifzCh);
      }
      _hifzRealtimeChannel = client
          .channel('public:hifz_records')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'hifz_records',
            callback: (_) => _scheduleHifzRefresh(),
          )
          .subscribe();
    } catch (e) {
      debugPrint('[StudentService] Realtime subscription note: $e');
    }
  }

  /// Fetch daily attendance records from Supabase (preserving pending offline marks).
  Future<void> fetchAttendanceFromCloud() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;
    try {
      final res = await client
          .from('student_attendance')
          .select('*, students(full_name, halaqah_id), profiles:teacher_id(full_name)')
          .order('session_date', ascending: false)
          .limit(1000);
      if (res is List) {
        _attendanceMap.clear();
        for (final item in res) {
          final map = Map<String, dynamic>.from(item as Map);
          final studentObj = JsonParsers.asMap(map['students']);
          final teacherObj = JsonParsers.asMap(map['profiles']);
          if (studentObj != null) {
            map['student_name'] = studentObj['full_name'];
            map['halaqah_id'] = studentObj['halaqah_id'];
          }
          if (teacherObj != null &&
              (map['marked_by'] == null ||
                  map['marked_by'].toString().trim().isEmpty)) {
            map['marked_by'] = teacherObj['full_name'];
          }
          final rec = AttendanceRecord.fromJson(map);
          _attendanceMap.putIfAbsent(rec.studentId, () => []).add(rec);
        }
        _applyPendingAttendanceOverlays();
        if (!_attendanceController.isClosed) {
          _attendanceController.add(Map.from(_attendanceMap));
        }
        await _saveAttendanceCache();
      }
    } catch (e) {
      debugPrint('[StudentService] fetchAttendanceFromCloud notice: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  /// Fetch weekly Quran progress reports from Supabase (preserving pending offline reports).
  Future<void> fetchWeeklyReportsFromCloud() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;
    try {
      final res = await client
          .from('weekly_reports')
          .select('*, students(full_name), profiles:teacher_id(full_name)')
          .order('created_at', ascending: false)
          .limit(200);
      if (res is List) {
        _weeklyReportsMap.clear();
        for (final item in res) {
          final map = Map<String, dynamic>.from(item as Map);
          final studentObj = JsonParsers.asMap(map['students']);
          final profObj = JsonParsers.asMap(map['profiles']);
          if (studentObj != null) {
            map['student_name'] = studentObj['full_name'];
          }
          if (profObj != null) {
            map['teacher_name'] = profObj['full_name'];
          }
          final report = WeeklyReport.fromJson(map);
          _weeklyReportsMap.putIfAbsent(report.studentId, () => []).add(report);
        }
        _applyPendingReportOverlays();
        if (!_studentsController.isClosed) {
          _studentsController.add(List.from(_students));
        }
        await _saveReportsCache();
      }
    } catch (e) {
      debugPrint('[StudentService] fetchWeeklyReportsFromCloud notice: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  /// Fetch individual Hifz logs from `public.hifz_records` (preserving offline overlays).
  Future<void> fetchHifzLogsFromCloud() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;
    try {
      final res = await client
          .from('hifz_records')
          .select('*, students(full_name), profiles:teacher_id(full_name)')
          .order('session_date', ascending: false)
          .order('created_at', ascending: false)
          .limit(1000);
      if (res is List) {
        _hifzLogsMap.clear();
        for (final item in res) {
          final map = Map<String, dynamic>.from(item as Map);
          final rec = HifzRecord.fromJson(map);
          _hifzLogsMap.putIfAbsent(rec.studentId, () => []).add(rec);
        }
        _applyPendingHifzOverlays();
        if (!_hifzController.isClosed) {
          _hifzController.add(Map.from(_hifzLogsMap));
        }
        await _saveHifzCache();
      }
    } catch (e) {
      debugPrint('[StudentService] fetchHifzLogsFromCloud notice: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  static bool _isValidUuid(String? str) => UuidV4.isValid(str);

  /// Fetch enrolled students from Supabase Cloud (preserving pending offline additions).
  Future<void> fetchStudentsFromCloud() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;

    try {
      final res = await client
          .from('students')
          .select(
            'id, full_name, age, gender, avatar_url, halaqah_id, city, woreda, education_status, current_juz, current_surah, current_ayah, date_of_birth, '
            'enrollment_date, sponsorship_type, monthly_tuition_amount, sponsored_discount_amount, registration_fee_paid, created_at, '
            'halaqahs:halaqah_id(name), '
            'parent_students(parent_id, profiles:parent_id(full_name, phone, email))',
          )
          .order('created_at', ascending: false)
          .limit(500);

      if (res is List) {
        final List<Student> cloudStudents = [];
        for (final item in res) {
          final map = Map<String, dynamic>.from(item as Map);
          final halaqahMap = JsonParsers.asMap(map['halaqahs']);
          if (halaqahMap != null) {
            map['halaqah_name'] = halaqahMap['name'];
          }
          final psList = map['parent_students'];
          if (psList is List && psList.isNotEmpty) {
            final firstPs = JsonParsers.asMap(psList.first);
            if (firstPs != null) {
              map['parent_id'] = firstPs['parent_id']?.toString();
              final prof = JsonParsers.asMap(firstPs['profiles']);
              if (prof != null) {
                map['parent_name'] = prof['full_name']?.toString() ?? 'Parent';
                map['parent_phone'] = prof['phone']?.toString() ?? '';
                map['parent_email'] = prof['email']?.toString();
              }
            }
          }
          cloudStudents.add(Student.fromJson(map));
        }

        _students
          ..clear()
          ..addAll(cloudStudents);
        _applyPendingStudentOverlays();
        if (!_studentsController.isClosed) {
          _studentsController.add(List.from(_students));
        }
        await _saveStudentsCache();
      }
    } catch (e) {
      debugPrint('[StudentService] Cloud fetch students error: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
    await fetchRegisteredParentsFromCloud();
  }

  /// Fetch registered parents from Supabase profiles.
  Future<void> fetchRegisteredParentsFromCloud() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;
    try {
      final res = await client
          .from('profiles')
          .select('id, full_name, phone, email')
          .eq('role', 'parent')
          .limit(500);
      if (res is List) {
        _cachedRegisteredParents.clear();
        for (final item in res) {
          final row = Map<String, dynamic>.from(item as Map);
          _cachedRegisteredParents.add({
            'id': JsonParsers.asString(row['id']),
            'name': JsonParsers.asNullableString(row['full_name']) ?? 'Parent',
            'phone': JsonParsers.asString(row['phone']),
            'email': JsonParsers.asString(row['email']),
          });
        }
        await _saveRegisteredParentsCache();
      }
    } catch (e) {
      debugPrint('[StudentService] Cloud fetch parents notice: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  /// Get list of all distinct registered parents for easy admin selection when enrolling students.
  List<Map<String, String>> getRegisteredParents() {
    final Map<String, Map<String, String>> parentMap = {};

    for (final p in _cachedRegisteredParents) {
      final pid = p['id'] ?? '';
      if (pid.isNotEmpty) {
        parentMap[pid] = {
          'id': pid,
          'name': p['name'] ?? 'Parent',
          'phone': p['phone'] ?? '',
          'email': p['email'] ?? '',
          'children': '',
        };
      }
    }

    for (final s in _students) {
      if (s.parentId != null && s.parentId!.isNotEmpty) {
        final children = _students
            .where((other) => other.parentId == s.parentId)
            .map((other) => other.fullName)
            .join(', ');

        parentMap[s.parentId!] = {
          'id': s.parentId!,
          'name': s.parentName,
          'phone': s.parentPhone,
          'email': s.parentEmail ?? '',
          'children': children,
        };
      }
    }

    return parentMap.values.toList();
  }

  /// Get students belonging to a specific Halaqah (Class).
  List<Student> getStudentsForHalaqah(String halaqahName, {String? halaqahId}) {
    final lowerName = halaqahName.trim().toLowerCase();
    final isPlaceholder = lowerName.isEmpty ||
        lowerName == 'assigned halaqah' ||
        lowerName == 'assigned class';
    if (isPlaceholder && (halaqahId == null || halaqahId.isEmpty)) {
      return [];
    }
    return _students.where((s) {
      if (halaqahId != null && halaqahId.isNotEmpty && s.halaqahId == halaqahId) {
        return true;
      }
      if (!isPlaceholder) {
        return s.halaqahName.toLowerCase().contains(lowerName) ||
            lowerName.contains(s.halaqahName.toLowerCase());
      }
      return false;
    }).toList();
  }

  /// Get students across multiple classes (used for multi-class / two-shift teachers).
  List<Student> getStudentsForHalaqahs(Iterable<String> halaqahIds) {
    final idSet = halaqahIds.where((id) => id.trim().isNotEmpty).toSet();
    if (idSet.isEmpty) return [];
    return _students
        .where((s) => s.halaqahId != null && idSet.contains(s.halaqahId))
        .toList();
  }

  /// Get students for a specific parent.
  List<Student> getStudentsForParent(String parentId, {String? parentEmail}) {
    return _students.where((s) {
      if (parentId.isNotEmpty && s.parentId == parentId) return true;
      if (parentEmail != null &&
          parentEmail.isNotEmpty &&
          s.parentEmail != null &&
          s.parentEmail!.toLowerCase() == parentEmail.toLowerCase()) {
        return true;
      }
      if (parentEmail != null &&
          parentEmail.isNotEmpty &&
          s.parentPhone.isNotEmpty &&
          s.parentPhone == parentEmail) {
        return true;
      }
      return false;
    }).toList();
  }

  /// Get attendance history for a student.
  List<AttendanceRecord> getAttendanceForStudent(String studentId) {
    return _attendanceMap[studentId] ?? [];
  }

  /// Get attendance record for a student on a specific date.
  AttendanceRecord? getTodayAttendanceForStudent(
    String studentId, {
    DateTime? date,
  }) {
    final targetDate = (date ?? DateTime.now()).toIso8601String().substring(0, 10);
    final history = _attendanceMap[studentId] ?? [];
    for (final att in history) {
      if (att.date.toIso8601String().substring(0, 10) == targetDate) {
        return att;
      }
    }
    return null;
  }

  /// Get weekly reports for a student.
  List<WeeklyReport> getWeeklyReportsForStudent(String studentId) {
    return _weeklyReportsMap[studentId] ?? [];
  }

  /// Get chronological Hifz logs for a student.
  List<HifzRecord> getHifzLogsForStudent(String studentId) {
    return _hifzLogsMap[studentId] ?? [];
  }

  /// All Hifz logs across all loaded students.
  List<HifzRecord> get allHifzLogs =>
      _hifzLogsMap.values.expand((e) => e).toList();

  /// Admin Action: Add new student (online-first, automatically queues offline with genuine UUID v4).
  Future<Student> addStudent({
    required String fullName,
    required int age,
    String? gender,
    String? avatarUrl,
    String? city,
    String? woreda,
    String? educationStatus,
    required String halaqahName,
    required String parentId,
    required String parentName,
    required String parentPhone,
    String? parentEmail,
    int currentJuz = 30,
    int currentSurah = 78,
    int currentAyah = 1,
    String? halaqahId,
    DateTime? enrollmentDate,
    String sponsorshipType = 'none',
    double monthlyTuitionAmount = 500.0,
    double sponsoredDiscountAmount = 0.0,
  }) async {
    final studentId = UuidV4.generate();
    final createdAt = DateTime.now();
    final effectiveEnrollment = enrollmentDate ?? createdAt;
    final createdAtIso = createdAt.toUtc().toIso8601String();
    final cleanGender = Student.normalizeGender(gender);
    final cleanCity = city?.trim().isNotEmpty == true ? city!.trim() : null;
    final cleanWoreda =
        woreda?.trim().isNotEmpty == true ? woreda!.trim() : null;
    final cleanEdu = educationStatus?.trim().isNotEmpty == true
        ? educationStatus!.trim()
        : null;
    final cleanSponsor = Student.normalizeSponsorshipType(sponsorshipType);

    final Map<String, dynamic> insertPayload = {
      'id': studentId,
      'full_name': fullName.trim(),
      'age': age,
      if (cleanGender != null) 'gender': cleanGender,
      if (cleanCity != null) 'city': cleanCity,
      if (cleanWoreda != null) 'woreda': cleanWoreda,
      if (cleanEdu != null) 'education_status': cleanEdu,
      'current_juz': currentJuz,
      'current_surah': currentSurah,
      'current_ayah': currentAyah,
      'enrollment_date': effectiveEnrollment.toIso8601String().substring(0, 10),
      'sponsorship_type': cleanSponsor,
      'monthly_tuition_amount': monthlyTuitionAmount,
      'sponsored_discount_amount': sponsoredDiscountAmount,
    };
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      insertPayload['avatar_url'] = avatarUrl;
    }
    if (_isValidUuid(halaqahId)) {
      insertPayload['halaqah_id'] = halaqahId;
    }

    Future<Student> applyLocally({required bool queueOffline}) async {
      final newStudent = Student(
        id: studentId,
        fullName: fullName.trim(),
        age: age,
        gender: cleanGender,
        avatarUrl: avatarUrl,
        city: cleanCity,
        woreda: cleanWoreda,
        educationStatus: cleanEdu,
        halaqahId: _isValidUuid(halaqahId) ? halaqahId : null,
        halaqahName: halaqahName,
        parentId: _isValidUuid(parentId) ? parentId : null,
        parentName: parentName,
        parentPhone: parentPhone,
        parentEmail: parentEmail,
        currentJuz: currentJuz,
        currentSurah: currentSurah,
        currentAyah: currentAyah,
        monthlyFeeStatus: cleanSponsor == 'full' ? 'paid' : 'pending',
        monthlyFeeAmount: cleanSponsor == 'full'
            ? 0.0
            : (monthlyTuitionAmount -
                    (cleanSponsor == 'partial' ? sponsoredDiscountAmount : 0.0))
                .clamp(0.0, double.infinity),
        enrollmentDate: effectiveEnrollment,
        sponsorshipType: cleanSponsor,
        monthlyTuitionAmount: monthlyTuitionAmount,
        sponsoredDiscountAmount: sponsoredDiscountAmount,
        createdAt: createdAt,
      );

      _students.removeWhere((s) => s.id == newStudent.id);
      _students.insert(0, newStudent);
      if (!_studentsController.isClosed) {
        _studentsController.add(List.from(_students));
      }
      await _saveStudentsCache();

      if (queueOffline) {
        await OfflineSyncService.instance.enqueue(
          entityType: OfflineEntityTypes.student,
          operation: 'upsert',
          id: studentId,
          payload: {
            ...insertPayload,
            'created_at': createdAtIso,
            '_halaqah_name': halaqahName,
            if (_isValidUuid(parentId)) '_parent_id': parentId,
            '_parent_name': parentName,
            '_parent_phone': parentPhone,
            if (parentEmail != null) '_parent_email': parentEmail,
          },
          displayLabel: 'Enroll: ${fullName.trim()}',
          triggerImmediateSync: false,
        );
      }
      return newStudent;
    }

    final client = SupabaseService.instance.client;
    if (!ConnectivityService.instance.isOnline || client == null) {
      return await applyLocally(queueOffline: true);
    }

    try {
      final inserted = await client
          .from('students')
          .upsert(insertPayload, onConflict: 'id')
          .select('id, created_at')
          .single();

      final finalStudentId = inserted['id']?.toString() ?? studentId;
      if (_isValidUuid(parentId)) {
        try {
          await client.from('parent_students').insert({
            'parent_id': parentId,
            'student_id': finalStudentId,
          });
        } catch (linkError) {
          try {
            await client.from('students').delete().eq('id', finalStudentId);
          } catch (_) {}
          throw Exception(
            'Could not link parent account: ${SupabaseService.cleanErrorMessage(linkError)}',
          );
        }
      }

      final syncedStudent = await applyLocally(queueOffline: false);
      if (_isValidUuid(parentId)) {
        PushNotificationService.instance.dispatchPushToUsers(
          userIds: [parentId],
          title: 'New Student Enrolled 🎓',
          body:
              '${syncedStudent.fullName} has been enrolled in $halaqahName and linked to your account.',
          type: 'general',
          data: {
            'student_id': syncedStudent.id,
            if (halaqahId != null) 'halaqah_id': halaqahId,
            'template_key': 'student_enrolled',
            'params': {
              'student_name': syncedStudent.fullName,
              'halaqah_name': halaqahName,
            },
          },
        );
      }
      return syncedStudent;
    } catch (e) {
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        return await applyLocally(queueOffline: true);
      }
      rethrow;
    }
  }

  /// Admin Action: Update an existing student's profile details and sex/gender.
  Future<Student> updateStudent({
    required Student existing,
    required String fullName,
    required int age,
    String? gender,
    String? avatarUrl,
    String? city,
    String? woreda,
    String? educationStatus,
    required String halaqahName,
    String? halaqahId,
    required int currentJuz,
    required int currentSurah,
    required int currentAyah,
    DateTime? enrollmentDate,
    String? sponsorshipType,
    double? monthlyTuitionAmount,
    double? sponsoredDiscountAmount,
    bool? registrationFeePaid,
  }) async {
    final cleanGender = Student.normalizeGender(gender);
    final cleanCity = city?.trim().isNotEmpty == true ? city!.trim() : null;
    final cleanWoreda =
        woreda?.trim().isNotEmpty == true ? woreda!.trim() : null;
    final cleanEdu = educationStatus?.trim().isNotEmpty == true
        ? educationStatus!.trim()
        : null;
    final resolvedHalaqahId =
        _isValidUuid(halaqahId) ? halaqahId : existing.halaqahId;
    final nextEnrollment = enrollmentDate ?? existing.enrollmentDate;
    final nextSponsor = sponsorshipType != null
        ? Student.normalizeSponsorshipType(sponsorshipType)
        : existing.sponsorshipType;
    final nextMonthly = monthlyTuitionAmount ?? existing.monthlyTuitionAmount;
    final nextDiscount =
        sponsoredDiscountAmount ?? existing.sponsoredDiscountAmount;
    final nextRegPaid = registrationFeePaid ?? existing.registrationFeePaid;

    final Map<String, dynamic> dbFields = {
      'full_name': fullName.trim(),
      'age': age,
      'gender': cleanGender,
      'city': cleanCity,
      'woreda': cleanWoreda,
      'education_status': cleanEdu,
      'current_juz': currentJuz,
      'current_surah': currentSurah,
      'current_ayah': currentAyah,
      'enrollment_date': nextEnrollment.toIso8601String().substring(0, 10),
      'sponsorship_type': nextSponsor,
      'monthly_tuition_amount': nextMonthly,
      'sponsored_discount_amount': nextDiscount,
      'registration_fee_paid': nextRegPaid,
      if (resolvedHalaqahId != null) 'halaqah_id': resolvedHalaqahId,
      if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatar_url': avatarUrl,
    };

    Future<Student> applyLocally({required bool queueOffline}) async {
      final updated = existing.copyWith(
        fullName: fullName.trim(),
        age: age,
        gender: cleanGender,
        city: cleanCity,
        woreda: cleanWoreda,
        educationStatus: cleanEdu,
        avatarUrl:
            (avatarUrl != null && avatarUrl.isNotEmpty) ? avatarUrl : existing.avatarUrl,
        halaqahId: resolvedHalaqahId,
        halaqahName: halaqahName,
        currentJuz: currentJuz,
        currentSurah: currentSurah,
        currentAyah: currentAyah,
        enrollmentDate: nextEnrollment,
        sponsorshipType: nextSponsor,
        monthlyTuitionAmount: nextMonthly,
        sponsoredDiscountAmount: nextDiscount,
        registrationFeePaid: nextRegPaid,
      );
      final idx = _students.indexWhere((s) => s.id == existing.id);
      if (idx != -1) {
        _students[idx] = updated;
      } else {
        _students.insert(0, updated);
      }
      if (!_studentsController.isClosed) {
        _studentsController.add(List.from(_students));
      }
      await _saveStudentsCache();

      if (queueOffline) {
        await OfflineSyncService.instance.enqueue(
          entityType: OfflineEntityTypes.student,
          operation: 'upsert',
          id: existing.id,
          payload: {
            'id': existing.id,
            ...dbFields,
            'created_at': existing.createdAt.toUtc().toIso8601String(),
            '_halaqah_name': halaqahName,
            if (_isValidUuid(existing.parentId)) '_parent_id': existing.parentId,
            '_parent_name': existing.parentName,
            '_parent_phone': existing.parentPhone,
            if (existing.parentEmail != null)
              '_parent_email': existing.parentEmail,
          },
          displayLabel: 'Update: ${fullName.trim()}',
          triggerImmediateSync: false,
        );
      }
      return updated;
    }

    final client = SupabaseService.instance.client;
    if (!ConnectivityService.instance.isOnline || client == null) {
      return await applyLocally(queueOffline: true);
    }

    try {
      await client.from('students').update(dbFields).eq('id', existing.id);
      return await applyLocally(queueOffline: false);
    } catch (e) {
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        return await applyLocally(queueOffline: true);
      }
      rethrow;
    }
  }

  /// Admin Action: Permanently remove a student record (online required).
  Future<bool> deleteStudent(String studentId) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }

    final client = SupabaseService.instance.client;
    if (client == null || !_isValidUuid(studentId)) {
      throw Exception(
          'Cannot delete student: invalid server connection or ID.');
    }

    await client.from('students').delete().eq('id', studentId);

    _students.removeWhere((s) => s.id == studentId);
    _attendanceMap.remove(studentId);
    _weeklyReportsMap.remove(studentId);
    if (!_studentsController.isClosed) {
      _studentsController.add(List.from(_students));
    }
    if (!_attendanceController.isClosed) {
      _attendanceController.add(Map.from(_attendanceMap));
    }

    await _saveStudentsCache();
    await _saveAttendanceCache();
    await _saveReportsCache();
    return true;
  }

  /// Teacher Action: Record or update daily attendance (works seamlessly offline & online).
  Future<AttendanceRecord> recordDailyAttendance({
    required String studentId,
    required String status,
    String? remarks,
    String? markedBy,
    DateTime? sessionDate,
  }) async {
    if (!_isValidUuid(studentId)) {
      throw Exception('Cannot record attendance: invalid student ID.');
    }

    final studentMatches = _students.where((s) => s.id == studentId);
    final student = studentMatches.isNotEmpty
        ? studentMatches.first
        : Student(
            id: studentId,
            fullName: 'Student',
            createdAt: DateTime.now(),
          );

    final date = sessionDate ?? DateTime.now();
    final markedAt = DateTime.now();
    final dateStr = date.toIso8601String().substring(0, 10);

    final defaultRemark = remarks?.trim().isNotEmpty == true
        ? remarks!.trim()
        : (status == 'present'
            ? 'Attended on time'
            : (status == 'late'
                ? 'Arrived late'
                : (status == 'absent'
                    ? 'Absent from class'
                    : 'Excused absence')));

    final teacherId = AuthSessionService.instance.userId;
    final resolvedMarkedBy = markedBy ??
        (AuthSessionService.instance.userName.isNotEmpty
            ? AuthSessionService.instance.userName
            : 'Assigned Ustaz');

    final existingAtt = getTodayAttendanceForStudent(student.id, date: date);
    final localId =
        (existingAtt != null && _isValidUuid(existingAtt.id))
            ? existingAtt.id
            : UuidV4.generate();

    final payload = <String, dynamic>{
      'student_id': student.id,
      'session_date': dateStr,
      'status': status,
      'remarks': defaultRemark,
      'recorded_at': markedAt.toUtc().toIso8601String(),
    };
    if (_isValidUuid(teacherId)) {
      payload['teacher_id'] = teacherId;
    }

    Future<AttendanceRecord> applyLocally({
      required String resolvedId,
      required DateTime recordedAt,
      required DateTime createdAt,
      required bool queueOffline,
    }) async {
      final record = AttendanceRecord(
        id: resolvedId,
        studentId: student.id,
        studentName: student.fullName,
        halaqahId: student.halaqahId,
        date: date,
        status: status,
        teacherRemarks: defaultRemark,
        markedBy: resolvedMarkedBy,
        recordedAt: recordedAt,
        createdAt: createdAt,
      );

      final studentHistory = _attendanceMap.putIfAbsent(student.id, () => []);
      final existingIndex = studentHistory.indexWhere(
        (att) => att.date.toIso8601String().substring(0, 10) == dateStr,
      );
      if (existingIndex != -1) {
        studentHistory[existingIndex] = record;
      } else {
        studentHistory.insert(0, record);
      }

      if (!_attendanceController.isClosed) {
        _attendanceController.add(Map.from(_attendanceMap));
      }
      await _saveAttendanceCache();

      if (queueOffline) {
        await OfflineSyncService.instance.enqueue(
          entityType: OfflineEntityTypes.attendance,
          operation: 'upsert',
          id: resolvedId,
          payload: {
            ...payload,
            'id': resolvedId,
            '_student_name': student.fullName,
            '_marked_by': resolvedMarkedBy,
          },
          displayLabel: 'Attendance: ${student.fullName} ($status)',
          triggerImmediateSync: false,
        );
      }
      return record;
    }

    final client = SupabaseService.instance.client;
    if (!ConnectivityService.instance.isOnline || client == null) {
      return await applyLocally(
        resolvedId: localId,
        recordedAt: markedAt,
        createdAt: markedAt,
        queueOffline: true,
      );
    }

    try {
      Map<String, dynamic> upserted;
      try {
        upserted = await client
            .from('student_attendance')
            .upsert(payload, onConflict: 'student_id,session_date')
            .select('id, created_at, recorded_at')
            .single();
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('recorded_at') &&
            (msg.contains('42703') ||
                msg.contains('pgrst204') ||
                msg.contains('column'))) {
          final fallbackPayload = Map<String, dynamic>.from(payload)
            ..remove('recorded_at');
          upserted = await client
              .from('student_attendance')
              .upsert(fallbackPayload, onConflict: 'student_id,session_date')
              .select('id, created_at')
              .single();
        } else {
          rethrow;
        }
      }

      final resolvedCreated = JsonParsers.asDateTime(upserted['created_at']);
      final resolvedRecorded = upserted['recorded_at'] != null
          ? JsonParsers.asDateTime(upserted['recorded_at'], markedAt)
          : markedAt;

      final record = await applyLocally(
        resolvedId: upserted['id']?.toString() ?? localId,
        recordedAt: resolvedRecorded,
        createdAt: resolvedCreated,
        queueOffline: false,
      );

      if (student.parentId != null && _isValidUuid(student.parentId)) {
        PushNotificationService.instance.dispatchPushToUsers(
          userIds: [student.parentId!],
          title: 'Daily Attendance Update',
          body:
              '${student.fullName} was marked ${status.toUpperCase()} ($dateStr • ${record.formattedTime}).',
          type: 'attendance',
          data: {
            'student_id': student.id,
            'status': status,
            'date': dateStr,
            'recorded_at': resolvedRecorded.toUtc().toIso8601String(),
            'template_key': 'attendance_marked',
            'params': {
              'student_name': student.fullName,
              'status': status,
              'date': '$dateStr ${record.formattedTime}',
            },
          },
        );
      }
      return record;
    } catch (e) {
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        return await applyLocally(
          resolvedId: localId,
          recordedAt: markedAt,
          createdAt: markedAt,
          queueOffline: true,
        );
      }
      rethrow;
    }
  }

  /// Teacher Action: Mark all students in teacher's assigned class as 'present' for the day.
  Future<void> markHalaqahAllPresent({
    required String halaqahName,
    String? halaqahId,
    String? markedBy,
    DateTime? date,
  }) async {
    final classStudents =
        getStudentsForHalaqah(halaqahName, halaqahId: halaqahId);
    for (final s in classStudents) {
      await recordDailyAttendance(
        studentId: s.id,
        status: 'present',
        remarks: 'Attended class on time',
        markedBy: markedBy,
        sessionDate: date,
      );
    }
  }

  int _computeWeeklyAttendanceDays(String studentId, DateTime weekStart) {
    final startDay = DateTime(weekStart.year, weekStart.month, weekStart.day);
    final history = _attendanceMap[studentId] ?? [];
    final attendedDates = <String>{};
    for (final att in history) {
      final attDay = DateTime(att.date.year, att.date.month, att.date.day);
      if (!attDay.isBefore(startDay) && (att.isPresent || att.isLate)) {
        attendedDates.add(attDay.toIso8601String().substring(0, 10));
      }
    }
    return attendedDates.length.clamp(0, 7);
  }

  /// Teacher/Admin Action: Post weekly progress report (works offline & online cleanly).
  Future<void> submitWeeklyReport({
    required String studentId,
    required String sabaq,
    required String sabqi,
    required String manzil,
    required String tajweedRating,
    required String remarks,
    int mistakesCount = 0,
    String? teacherName,
  }) async {
    if (!_isValidUuid(studentId)) {
      throw Exception('Cannot save weekly report: invalid student ID.');
    }

    final studentMatches = _students.where((s) => s.id == studentId);
    final student = studentMatches.isNotEmpty
        ? studentMatches.first
        : Student(
            id: studentId,
            fullName: 'Student',
            createdAt: DateTime.now(),
          );

    final reportId = UuidV4.generate();
    final now = DateTime.now();
    final weekStart = now.subtract(const Duration(days: 7));
    final realAttendanceDays =
        _computeWeeklyAttendanceDays(student.id, weekStart);

    final teacherId = AuthSessionService.instance.userId;
    final resolvedTeacherName = teacherName ??
        (AuthSessionService.instance.userName.isNotEmpty
            ? AuthSessionService.instance.userName
            : 'Assigned Ustaz');

    final payload = <String, dynamic>{
      'id': reportId,
      'student_id': student.id,
      'week_start_date': weekStart.toIso8601String().substring(0, 10),
      'sabaq': sabaq,
      'sabqi': sabqi,
      'manzil': manzil,
      'tajweed_rating': tajweedRating,
      'teacher_remarks': remarks,
      'attendance_days': realAttendanceDays,
      'mistakes_count': mistakesCount,
    };
    if (_isValidUuid(teacherId)) {
      payload['teacher_id'] = teacherId;
    }

    Future<void> applyLocally({
      required String resolvedId,
      required DateTime createdAt,
      required bool queueOffline,
    }) async {
      final report = WeeklyReport(
        id: resolvedId,
        studentId: student.id,
        studentName: student.fullName,
        weekStartDate: weekStart,
        weekEndDate: now,
        sabaq: sabaq,
        sabqi: sabqi,
        manzil: manzil,
        daysPresent: realAttendanceDays,
        totalDays: 5,
        tajweedRating: tajweedRating,
        mistakesCount: mistakesCount,
        teacherRemarks: remarks,
        teacherName: resolvedTeacherName,
        createdAt: createdAt,
      );

      final list = _weeklyReportsMap.putIfAbsent(student.id, () => []);
      list.removeWhere((r) => r.id == resolvedId);
      list.insert(0, report);
      if (!_studentsController.isClosed) {
        _studentsController.add(List.from(_students));
      }
      await _saveReportsCache();

      if (queueOffline) {
        await OfflineSyncService.instance.enqueue(
          entityType: OfflineEntityTypes.weeklyReport,
          operation: 'upsert',
          id: resolvedId,
          payload: {
            ...payload,
            '_student_name': student.fullName,
            '_teacher_name': resolvedTeacherName,
            '_week_end_date': now.toUtc().toIso8601String(),
          },
          displayLabel: 'Weekly Report: ${student.fullName}',
          triggerImmediateSync: false,
        );
      }
    }

    final client = SupabaseService.instance.client;
    if (!ConnectivityService.instance.isOnline || client == null) {
      await applyLocally(
        resolvedId: reportId,
        createdAt: now,
        queueOffline: true,
      );
      return;
    }

    try {
      final inserted = await client
          .from('weekly_reports')
          .upsert(payload, onConflict: 'id')
          .select('id, created_at')
          .single();
      final finalId = inserted['id']?.toString() ?? reportId;

      await applyLocally(
        resolvedId: finalId,
        createdAt: JsonParsers.asDateTime(inserted['created_at']),
        queueOffline: false,
      );

      if (student.parentId != null && _isValidUuid(student.parentId)) {
        PushNotificationService.instance.dispatchPushToUsers(
          userIds: [student.parentId!],
          title: 'Weekly Quran Progress Report',
          body:
              'Weekly report for ${student.fullName}: $sabaq ($tajweedRating).',
          type: 'weekly_report',
          data: {
            'student_id': student.id,
            if (finalId.isNotEmpty) 'report_id': finalId,
            'template_key': 'weekly_report',
            'params': {
              'student_name': student.fullName,
              'sabaq': sabaq,
              'rating': tajweedRating,
            },
          },
        );
      }
    } catch (e) {
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        await applyLocally(
          resolvedId: reportId,
          createdAt: now,
          queueOffline: true,
        );
        return;
      }
      rethrow;
    }
  }

  /// Teacher/Admin Action: Record a structured Hifz recitation entry in `public.hifz_records`
  /// and synchronize the student's current Juz/Surah/Ayah milestone (works online & offline).
  Future<HifzRecord> recordHifzLog({
    required String studentId,
    required int juzNumber,
    required int surahNumber,
    required int ayahStart,
    required int ayahEnd,
    String sessionType = 'sabaq',
    String rating = 'good',
    int mistakesCount = 0,
    String? tajweedNotes,
    DateTime? sessionDate,
    String? teacherName,
  }) async {
    if (!_isValidUuid(studentId)) {
      throw Exception('Cannot record Hifz log: invalid student ID.');
    }

    final studentMatches = _students.where((s) => s.id == studentId);
    final student = studentMatches.isNotEmpty
        ? studentMatches.first
        : Student(
            id: studentId,
            fullName: 'Student',
            createdAt: DateTime.now(),
          );

    final recId = UuidV4.generate();
    final effectiveDate = sessionDate ?? DateTime.now();
    final dateStr = effectiveDate.toIso8601String().substring(0, 10);
    final cleanJuz = juzNumber.clamp(1, 30);
    final cleanSurah = SurahNames.validatedSurahForJuz(cleanJuz, surahNumber);
    final cleanStart = ayahStart.clamp(1, 286);
    final cleanEnd = ayahEnd.clamp(cleanStart, 286);
    final cleanType = HifzRecord.normalizeSessionType(sessionType);
    final cleanRating = HifzRecord.normalizeRating(rating);
    final cleanMistakes = mistakesCount < 0 ? 0 : mistakesCount;
    final cleanNotes = tajweedNotes?.trim().isNotEmpty == true
        ? tajweedNotes!.trim()
        : null;

    final teacherId = AuthSessionService.instance.userId;
    final resolvedTeacherName = teacherName ??
        (AuthSessionService.instance.userName.isNotEmpty
            ? AuthSessionService.instance.userName
            : 'Assigned Ustaz');

    final payload = <String, dynamic>{
      'id': recId,
      'student_id': student.id,
      'juz_number': cleanJuz,
      'surah_number': cleanSurah,
      'ayah_start': cleanStart,
      'ayah_end': cleanEnd,
      'session_type': cleanType,
      'rating': cleanRating,
      'mistakes_count': cleanMistakes,
      if (cleanNotes != null) 'tajweed_notes': cleanNotes,
      'session_date': dateStr,
    };
    if (_isValidUuid(teacherId)) {
      payload['teacher_id'] = teacherId;
    }

    Future<HifzRecord> applyLocally({
      required String resolvedId,
      required DateTime createdAt,
      required bool queueOffline,
    }) async {
      final rec = HifzRecord(
        id: resolvedId,
        studentId: student.id,
        studentName: student.fullName,
        teacherId: _isValidUuid(teacherId) ? teacherId : null,
        teacherName: resolvedTeacherName,
        juzNumber: cleanJuz,
        surahNumber: cleanSurah,
        ayahStart: cleanStart,
        ayahEnd: cleanEnd,
        sessionType: cleanType,
        rating: cleanRating,
        mistakesCount: cleanMistakes,
        tajweedNotes: cleanNotes,
        sessionDate: effectiveDate,
        createdAt: createdAt,
      );

      final list = _hifzLogsMap.putIfAbsent(student.id, () => []);
      list.removeWhere((r) => r.id == resolvedId);
      list.insert(0, rec);
      list.sort((a, b) {
        final cmp = b.sessionDate.compareTo(a.sessionDate);
        return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
      });
      if (!_hifzController.isClosed) {
        _hifzController.add(Map.from(_hifzLogsMap));
      }
      await _saveHifzCache();

      // Keep student's current milestone synced if this log is the latest session
      final latestRecord = list.first;
      if (latestRecord.id == rec.id) {
        final idx = _students.indexWhere((s) => s.id == student.id);
        if (idx != -1) {
          _students[idx] = _students[idx].copyWith(
            currentJuz: cleanJuz,
            currentSurah: cleanSurah,
            currentAyah: cleanEnd,
          );
          if (!_studentsController.isClosed) {
            _studentsController.add(List.from(_students));
          }
          await _saveStudentsCache();
        }
      }

      if (queueOffline) {
        await OfflineSyncService.instance.enqueue(
          entityType: OfflineEntityTypes.hifz,
          operation: 'upsert',
          id: resolvedId,
          payload: {
            ...payload,
            'id': resolvedId,
            '_student_name': student.fullName,
            '_teacher_name': resolvedTeacherName,
          },
          displayLabel: 'Hifz: ${student.fullName} (Juz $cleanJuz)',
          triggerImmediateSync: false,
        );
      }
      return rec;
    }

    final client = SupabaseService.instance.client;
    if (!ConnectivityService.instance.isOnline || client == null) {
      return await applyLocally(
        resolvedId: recId,
        createdAt: DateTime.now(),
        queueOffline: true,
      );
    }

    try {
      final inserted = await client
          .from('hifz_records')
          .upsert(payload, onConflict: 'id')
          .select('id, created_at')
          .single();
      final finalId = inserted['id']?.toString() ?? recId;

      try {
        await client.from('students').update({
          'current_juz': cleanJuz,
          'current_surah': cleanSurah,
          'current_ayah': cleanEnd,
        }).eq('id', student.id);
      } catch (syncErr) {
        debugPrint('[StudentService] student milestone sync note: $syncErr');
      }

      final record = await applyLocally(
        resolvedId: finalId,
        createdAt: JsonParsers.asDateTime(inserted['created_at']),
        queueOffline: false,
      );

      if (student.parentId != null && _isValidUuid(student.parentId)) {
        final surahName = SurahNames.nameFor(cleanSurah);
        PushNotificationService.instance.dispatchPushToUsers(
          userIds: [student.parentId!],
          title: 'Hifz Progress Logged',
          body:
              '${student.fullName}: Juz $cleanJuz • $surahName ($cleanStart-$cleanEnd).',
          type: 'hifz',
          data: {
            'student_id': student.id,
            'hifz_id': finalId,
          },
        );
      }
      return record;
    } catch (e) {
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        return await applyLocally(
          resolvedId: recId,
          createdAt: DateTime.now(),
          queueOffline: true,
        );
      }
      rethrow;
    }
  }
}
