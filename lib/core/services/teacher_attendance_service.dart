import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/teacher_attendance.dart';
import '../utils/json_parsers.dart';
import 'auth_session_service.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';
import 'supabase_service.dart';

/// Singleton service managing shift-aware Teacher Attendance check-ins,
/// Admin/Superadmin approvals, and weekly/monthly performance reports.
class TeacherAttendanceService {
  TeacherAttendanceService._();

  static final TeacherAttendanceService instance =
      TeacherAttendanceService._();

  static const String _selectColumns =
      '*, teacher:profiles!teacher_id(full_name), halaqah:halaqahs!halaqah_id(name)';

  final List<TeacherAttendanceRecord> _records = [];
  bool _cacheLoaded = false;
  RealtimeChannel? _channel;
  Timer? _realtimeDebounce;

  final StreamController<List<TeacherAttendanceRecord>> _recordsController =
      StreamController<List<TeacherAttendanceRecord>>.broadcast();

  Stream<List<TeacherAttendanceRecord>> get recordsStream =>
      _recordsController.stream;
  List<TeacherAttendanceRecord> get allRecords => List.unmodifiable(_records);

  String get _uid => AuthSessionService.instance.userId.isNotEmpty
      ? AuthSessionService.instance.userId
      : (SupabaseService.instance.currentUser?.id ?? '');

  void _emit() {
    if (!_recordsController.isClosed) {
      _recordsController.add(List.unmodifiable(_records));
    }
  }

  Future<void> _saveToCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'teacher_attendance',
      _records.map((r) => r.toJson()).toList(),
    );
  }

  Future<void> _loadFromCache() async {
    if (_cacheLoaded) return;
    final uid = _uid;
    if (uid.isEmpty) return;
    _cacheLoaded = true;
    try {
      final cached = await LocalStorageService.instance
          .getUserJsonList(uid, 'teacher_attendance');
      if (cached.isNotEmpty && _records.isEmpty) {
        _records
          ..clear()
          ..addAll(cached.map(TeacherAttendanceRecord.fromJson));
        _sortRecords();
        _emit();
      }
    } catch (e) {
      debugPrint('[TeacherAttendanceService] Cache load note: $e');
    }
  }

  void _sortRecords() {
    _records.sort((a, b) {
      final cmpDate = b.sessionDate.compareTo(a.sessionDate);
      if (cmpDate != 0) return cmpDate;
      return b.checkedInAt.compareTo(a.checkedInAt);
    });
  }

  Future<void> refreshAndSubscribe() async {
    if (!(AuthSessionService.instance.isTeacher ||
        AuthSessionService.instance.isAdmin)) {
      return;
    }
    await _loadFromCache();
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    await fetchFromCloud();

    try {
      final oldCh = _channel;
      _channel = null;
      if (oldCh != null) {
        await client.removeChannel(oldCh);
      }
      _channel = client
          .channel('public:teacher_attendance')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'teacher_attendance',
            callback: (_) => _scheduleRefresh(),
          )
          .subscribe();
    } catch (e) {
      debugPrint('[TeacherAttendanceService] Realtime note: $e');
    }
  }

  void _scheduleRefresh() {
    _realtimeDebounce?.cancel();
    _realtimeDebounce = Timer(const Duration(milliseconds: 1200), () {
      if (SupabaseService.instance.currentUser != null) {
        fetchFromCloud();
      }
    });
  }

  Future<void> fetchFromCloud() async {
    await _loadFromCache();
    if (!(AuthSessionService.instance.isTeacher ||
        AuthSessionService.instance.isAdmin)) {
      return;
    }
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;

    try {
      final res = await client
          .from('teacher_attendance')
          .select(_selectColumns)
          .order('session_date', ascending: false)
          .order('checked_in_at', ascending: false)
          .limit(500);
      if (res is List) {
        _records
          ..clear()
          ..addAll(
            res
                .whereType<Map>()
                .map((e) => TeacherAttendanceRecord.fromJson(
                      Map<String, dynamic>.from(e),
                    )),
          );
        _sortRecords();
        _emit();
        await _saveToCache();
      }
    } catch (e) {
      debugPrint('[TeacherAttendanceService] Fetch error: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  Future<void> clearOnLogout() async {
    final uid = _uid;
    final client = SupabaseService.instance.client;
    _realtimeDebounce?.cancel();
    _realtimeDebounce = null;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        await client?.removeChannel(ch);
      } catch (_) {}
    }
    _records.clear();
    _cacheLoaded = false;
    _emit();
    if (uid.isNotEmpty) {
      await LocalStorageService.instance
          .removeUserCache(uid, 'teacher_attendance');
    }
  }

  TeacherAttendanceRecord? getTodayRecordForShift(
    String teacherId,
    String shift, {
    DateTime? date,
  }) {
    final targetKey = (date ?? DateTime.now()).toIso8601String().substring(0, 10);
    final normShift = shift.toLowerCase();
    for (final rec in _records) {
      if (rec.teacherId == teacherId &&
          rec.sessionDateKey == targetKey &&
          rec.shift.toLowerCase() == normShift) {
        return rec;
      }
    }
    return null;
  }

  /// Teacher logs daily shift attendance with server-verified `NOW()` timestamp.
  Future<TeacherAttendanceRecord> logMyAttendance({
    required String shift,
    String? halaqahId,
    String? halaqahName,
    String? notes,
  }) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) {
      throw Exception('Please sign in to log attendance.');
    }

    final rpcRes = await client.rpc(
      'teacher_log_attendance',
      params: {
        'p_shift': shift.trim().toLowerCase(),
        if (halaqahId != null && halaqahId.trim().isNotEmpty)
          'p_halaqah_id': halaqahId.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'p_notes': notes.trim(),
      },
    );

    if (rpcRes is Map && rpcRes['success'] == false) {
      throw Exception(
        rpcRes['message']?.toString() ?? 'Could not log attendance.',
      );
    }

    if (rpcRes is Map && rpcRes['record'] is Map) {
      final raw = Map<String, dynamic>.from(rpcRes['record'] as Map);
      if (halaqahName != null && halaqahName.trim().isNotEmpty) {
        raw['halaqah_name'] ??= halaqahName.trim();
      }
      final record = TeacherAttendanceRecord.fromJson(raw);
      _records.removeWhere((r) => r.id == record.id);
      _records.insert(0, record);
      _sortRecords();
      _emit();
      await _saveToCache();
      return record;
    }

    await fetchFromCloud();
    final today = getTodayRecordForShift(_uid, shift);
    if (today != null) return today;
    throw Exception('Attendance logged, please pull down to refresh.');
  }

  /// Admin/Superadmin approves, marks late, or declines a teacher's check-in.
  Future<TeacherAttendanceRecord?> reviewAttendance({
    required String recordId,
    required String status,
    String? notes,
  }) async {
    if (!AuthSessionService.instance.isAdmin) {
      throw Exception('Only administrators can review teacher attendance.');
    }
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) {
      throw Exception('Not connected to the server.');
    }

    final rpcRes = await client.rpc(
      'admin_review_teacher_attendance',
      params: {
        'p_attendance_id': recordId,
        'p_status': status.trim().toLowerCase(),
        if (notes != null && notes.trim().isNotEmpty) 'p_notes': notes.trim(),
      },
    );

    if (rpcRes is Map && rpcRes['success'] == false) {
      throw Exception(
        rpcRes['message']?.toString() ?? 'Could not review attendance.',
      );
    }

    final idx = _records.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final existing = _records[idx];
      final updated = existing.copyWith(
        status: status.trim().toLowerCase(),
        notes: (notes != null && notes.trim().isNotEmpty)
            ? notes.trim()
            : existing.notes,
        reviewedBy: AuthSessionService.instance.userId,
        reviewedByName: AuthSessionService.instance.userName,
        reviewedAt: DateTime.now(),
      );
      _records[idx] = updated;
      _emit();
      await _saveToCache();
      return updated;
    }

    await fetchFromCloud();
    return null;
  }

  /// Admin/Superadmin manually records or updates a teacher's shift status.
  Future<TeacherAttendanceRecord> adminRecordAttendance({
    required String teacherId,
    required String teacherName,
    required DateTime sessionDate,
    required String shift,
    String? halaqahId,
    String? halaqahName,
    required String status,
    String? notes,
  }) async {
    if (!AuthSessionService.instance.isAdmin) {
      throw Exception('Only administrators can record teacher attendance.');
    }
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) {
      throw Exception('Not connected to the server.');
    }

    final now = DateTime.now().toUtc();
    final dateStr = sessionDate.toIso8601String().substring(0, 10);
    final payload = <String, dynamic>{
      'teacher_id': teacherId,
      if (halaqahId != null && halaqahId.trim().isNotEmpty)
        'halaqah_id': halaqahId.trim(),
      'session_date': dateStr,
      'shift': shift.trim().toLowerCase(),
      'checked_in_at': now.toIso8601String(),
      'status': status.trim().toLowerCase(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'reviewed_by': AuthSessionService.instance.userId,
      'reviewed_by_name': AuthSessionService.instance.userName,
      'reviewed_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };

    final res = await client
        .from('teacher_attendance')
        .upsert(payload, onConflict: 'teacher_id,session_date,shift')
        .select(_selectColumns)
        .single();

    final record = TeacherAttendanceRecord.fromJson(
      Map<String, dynamic>.from(res),
    );
    _records.removeWhere((r) => r.id == record.id);
    _records.insert(0, record);
    _sortRecords();
    _emit();
    await _saveToCache();
    return record;
  }

  /// Compute weekly or monthly teacher performance summaries for [startDate..endDate].
  List<TeacherPerformanceSummary> computeReport({
    required DateTime startDate,
    required DateTime endDate,
    required List<Map<String, String>> teachers,
    String shiftFilter = 'all',
  }) {
    final startKey = startDate.toIso8601String().substring(0, 10);
    final endKey = endDate.toIso8601String().substring(0, 10);
    final normShift = shiftFilter.toLowerCase();

    final namesById = <String, String>{};
    for (final t in teachers) {
      final tid = t['id']?.trim() ?? '';
      final tName = t['full_name']?.trim() ?? t['name']?.trim() ?? '';
      if (tid.isNotEmpty) {
        namesById[tid] = tName.isNotEmpty ? tName : 'Ustaz';
      }
    }

    final grouped = <String, List<TeacherAttendanceRecord>>{};
    for (final tid in namesById.keys) {
      grouped[tid] = [];
    }

    for (final rec in _records) {
      if (rec.sessionDateKey.compareTo(startKey) < 0 ||
          rec.sessionDateKey.compareTo(endKey) > 0) {
        continue;
      }
      if (normShift != 'all' && rec.shift.toLowerCase() != normShift) {
        continue;
      }
      namesById.putIfAbsent(rec.teacherId, () => rec.teacherName);
      grouped.putIfAbsent(rec.teacherId, () => []).add(rec);
    }

    final summaries = <TeacherPerformanceSummary>[];
    for (final entry in grouped.entries) {
      final tid = entry.key;
      final list = entry.value;
      int present = 0;
      int late = 0;
      int absent = 0;
      int excused = 0;
      int pending = 0;
      int rejected = 0;
      int morning = 0;
      int afternoon = 0;
      int totalMins = 0;
      int checkInCount = 0;

      for (final r in list) {
        if (r.isAfternoon) {
          afternoon++;
        } else {
          morning++;
        }
        switch (r.status) {
          case 'present':
            present++;
            break;
          case 'late':
            late++;
            break;
          case 'absent':
            absent++;
            break;
          case 'excused':
            excused++;
            break;
          case 'rejected':
            rejected++;
            break;
          default:
            pending++;
            break;
        }
        if (r.isPresent || r.isLate || r.isPending) {
          final localTime = r.checkedInAt.toLocal();
          totalMins += localTime.hour * 60 + localTime.minute;
          checkInCount++;
        }
      }

      summaries.add(
        TeacherPerformanceSummary(
          teacherId: tid,
          teacherName: namesById[tid] ?? 'Ustaz',
          totalLogs: list.length,
          presentCount: present,
          lateCount: late,
          absentCount: absent,
          excusedCount: excused,
          pendingCount: pending,
          rejectedCount: rejected,
          morningCount: morning,
          afternoonCount: afternoon,
          averageCheckInMinutes:
              checkInCount > 0 ? (totalMins ~/ checkInCount) : null,
        ),
      );
    }

    summaries.sort((a, b) {
      final rateCmp = b.attendanceRate.compareTo(a.attendanceRate);
      if (rateCmp != 0) return rateCmp;
      return a.teacherName.toLowerCase().compareTo(b.teacherName.toLowerCase());
    });
    return summaries;
  }
}
