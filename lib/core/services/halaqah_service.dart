import 'package:flutter/foundation.dart';
import '../models/halaqah.dart';
import '../utils/json_parsers.dart';
import 'auth_session_service.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';
import 'student_service.dart';
import 'supabase_service.dart';

/// Singleton Service managing dynamic Halaqahs (Study Circles) with
/// user-scoped offline caching and network-safe cloud operations.
class HalaqahService {
  HalaqahService._();
  static final HalaqahService instance = HalaqahService._();

  final List<Halaqah> _halaqahs = [];
  bool _cacheLoaded = false;
  final ValueNotifier<List<Halaqah>> halaqahsNotifier =
      ValueNotifier<List<Halaqah>>([]);

  List<Halaqah> get halaqahs => List.unmodifiable(_halaqahs);

  String get _uid => AuthSessionService.instance.userId.isNotEmpty
      ? AuthSessionService.instance.userId
      : (SupabaseService.instance.currentUser?.id ?? '');

  Future<void> _saveToCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    final jsonList = _halaqahs.map((h) => h.toJson()).toList();
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'halaqahs',
      jsonList,
    );
  }

  Future<void> _loadFromCache() async {
    if (_cacheLoaded) return;
    final uid = _uid;
    if (uid.isEmpty) return;
    _cacheLoaded = true;
    try {
      final cached =
          await LocalStorageService.instance.getUserJsonList(uid, 'halaqahs');
      if (cached.isNotEmpty && _halaqahs.isEmpty) {
        _halaqahs.clear();
        for (final item in cached) {
          _halaqahs.add(Halaqah.fromJson(item));
        }
        halaqahsNotifier.value = List.from(_halaqahs);
        debugPrint(
          '[HalaqahService] Loaded ${_halaqahs.length} halaqahs from user offline cache.',
        );
      }
    } catch (e) {
      debugPrint('[HalaqahService] Cache load error: $e');
    }
  }

  /// Initialize from user-scoped cache first and fetch authoritative halaqahs from Supabase.
  Future<void> fetchHalaqahs() async {
    await _loadFromCache();
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;

    try {
      final res = await client
          .from('halaqahs')
          .select('*, profiles:teacher_id(full_name)')
          .order('name', ascending: true)
          .limit(100);

      if (res is List) {
        _halaqahs.clear();
        for (final item in res) {
          final row = Map<String, dynamic>.from(item as Map);
          final profileMap = JsonParsers.asMap(row['profiles']);
          final teacherName =
              JsonParsers.asNullableString(profileMap?['full_name']) ??
                  'Unassigned';
          final halaqahName = JsonParsers.asString(row['name']);
          final halaqahId = JsonParsers.asString(row['id']);
          final halaqah = Halaqah.fromJson({
            ...row,
            'teacher_name': teacherName,
            'student_count': StudentService.instance
                .getStudentsForHalaqah(halaqahName, halaqahId: halaqahId)
                .length,
          });
          _halaqahs.add(halaqah);
        }
        halaqahsNotifier.value = List.from(_halaqahs);
        await _saveToCache();
      }
    } catch (e) {
      debugPrint('[HalaqahService] Supabase fetch halaqahs error: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  static bool _isValidUuid(String? str) {
    if (str == null) return false;
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegex.hasMatch(str.trim());
  }

  /// Admin creates a brand new Halaqah in Supabase (online required).
  Future<Halaqah> createHalaqah({
    required String name,
    String? teacherId,
    String? teacherName,
    String shift = 'morning',
    String? schedule,
    String? description,
  }) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }

    final cleanShift = Halaqah.normalizeShift(shift);
    final cleanSchedule = (schedule != null && schedule.isNotEmpty)
        ? schedule.trim()
        : 'Daily Recitation Session';
    final cleanDescription = description?.trim() ?? '';
    final cleanTeacherName = (teacherName != null && teacherName.isNotEmpty)
        ? teacherName
        : 'Unassigned';

    final client = SupabaseService.instance.client;
    if (client == null) {
      throw Exception(
          'Unable to connect to server. Please check your connection.');
    }

    final Map<String, dynamic> payload = {
      'name': name.trim(),
      'shift': cleanShift,
      'description': cleanDescription,
      'schedule': cleanSchedule,
    };
    if (teacherId != null && _isValidUuid(teacherId)) {
      payload['teacher_id'] = teacherId;
    }

    final res = await client.from('halaqahs').insert(payload).select().single();
    final finalId = res['id']?.toString() ?? '';
    if (finalId.isEmpty) {
      throw Exception('Failed to create class in cloud.');
    }

    final halaqah = Halaqah(
      id: finalId,
      name: name.trim(),
      teacherId:
          (teacherId != null && _isValidUuid(teacherId)) ? teacherId : null,
      teacherName: cleanTeacherName,
      shift: cleanShift,
      schedule: cleanSchedule,
      description: cleanDescription,
      studentCount: 0,
      createdAt: JsonParsers.asDateTime(res['created_at']),
    );

    _halaqahs.removeWhere((h) => h.id == halaqah.id);
    _halaqahs.add(halaqah);
    halaqahsNotifier.value = List.from(_halaqahs);
    await _saveToCache();

    return halaqah;
  }

  /// Admin updates an existing Halaqah (online required).
  Future<void> updateHalaqah(Halaqah updated) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }

    final client = SupabaseService.instance.client;
    if (client == null || !_isValidUuid(updated.id)) {
      throw Exception('Cannot update class: invalid connection or ID.');
    }

    final Map<String, dynamic> updatePayload = {
      'name': updated.name.trim(),
      'shift': Halaqah.normalizeShift(updated.shift),
      'description': updated.description.trim(),
      'schedule': updated.schedule.trim(),
      'teacher_id':
          (updated.teacherId != null && _isValidUuid(updated.teacherId))
              ? updated.teacherId
              : null,
    };
    await client.from('halaqahs').update(updatePayload).eq('id', updated.id);

    final index = _halaqahs.indexWhere((h) => h.id == updated.id);
    if (index != -1) {
      _halaqahs[index] = updated;
      halaqahsNotifier.value = List.from(_halaqahs);
    }
    await _saveToCache();
  }

  /// All classes currently assigned to [teacherId].
  List<Halaqah> getHalaqahsForTeacher(String teacherId) {
    if (teacherId.trim().isEmpty) return const [];
    return _halaqahs.where((h) => h.teacherId == teacherId).toList();
  }

  /// Assign a teacher to one or multiple classes (two-shift / multi-class support).
  Future<bool> setTeacherHalaqahs({
    required String teacherId,
    required String teacherName,
    required List<String> halaqahIds,
  }) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final cleanIds = halaqahIds.where(_isValidUuid).toSet().toList();
    final client = SupabaseService.instance.client;
    if (client != null && _isValidUuid(teacherId)) {
      try {
        final rpcRes = await client.rpc(
          'admin_set_teacher_halaqahs',
          params: {
            'p_teacher_id': teacherId,
            'p_halaqah_ids': cleanIds,
          },
        );
        if (rpcRes is Map && rpcRes['success'] == false) {
          throw Exception(
            rpcRes['message']?.toString() ?? 'Failed to assign classes.',
          );
        }
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final missingRpc = msg.contains('42883') ||
            msg.contains('pgrst202') ||
            msg.contains('could not find the function');
        if (!missingRpc) {
          debugPrint('[HalaqahService] setTeacherHalaqahs error: $e');
          rethrow;
        }
        await client
            .from('halaqahs')
            .update({'teacher_id': null}).eq('teacher_id', teacherId);
        if (cleanIds.isNotEmpty) {
          await client
              .from('halaqahs')
              .update({'teacher_id': teacherId}).inFilter('id', cleanIds);
        }
        final firstMatch = _halaqahs.where((h) => cleanIds.contains(h.id));
        await client.from('profiles').update({
          'halaqah_id': cleanIds.isNotEmpty ? cleanIds.first : null,
          'halaqah_name':
              firstMatch.isNotEmpty ? firstMatch.first.name : null,
        }).eq('id', teacherId);
      }
    }

    for (var i = 0; i < _halaqahs.length; i++) {
      final existing = _halaqahs[i];
      if (cleanIds.contains(existing.id)) {
        _halaqahs[i] = existing.copyWith(
          teacherId: teacherId,
          teacherName: teacherName,
        );
      } else if (existing.teacherId == teacherId) {
        _halaqahs[i] = existing.copyWith(
          clearTeacher: true,
          teacherName: 'Unassigned',
        );
      }
    }
    halaqahsNotifier.value = List.from(_halaqahs);
    await _saveToCache();
    await fetchHalaqahs();
    return true;
  }

  /// Admin deletes a Halaqah (online required).
  Future<void> deleteHalaqah(String halaqahId) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }

    final client = SupabaseService.instance.client;
    if (client == null || !_isValidUuid(halaqahId)) {
      throw Exception('Cannot delete class: invalid connection or ID.');
    }

    await client.from('halaqahs').delete().eq('id', halaqahId);

    _halaqahs.removeWhere((h) => h.id == halaqahId);
    halaqahsNotifier.value = List.from(_halaqahs);
    await _saveToCache();
  }

  /// Assign teacher to a class without wiping their other classes (or unassign all if empty).
  Future<bool> assignTeacher({
    required String halaqahId,
    required String teacherId,
    required String teacherName,
  }) async {
    if (halaqahId.trim().isEmpty) {
      return unassignTeacher(teacherId);
    }
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }

    final targetIdx = _halaqahs.indexWhere((h) => h.id == halaqahId);
    final String targetName =
        targetIdx != -1 ? _halaqahs[targetIdx].name : 'Class';

    final client = SupabaseService.instance.client;
    if (client != null && _isValidUuid(halaqahId) && _isValidUuid(teacherId)) {
      try {
        final rpcRes = await client.rpc(
          'admin_assign_teacher_halaqah',
          params: {
            'p_teacher_id': teacherId,
            'p_halaqah_id': halaqahId,
          },
        );
        if (rpcRes is Map && rpcRes['success'] == false) {
          throw Exception(
              rpcRes['message']?.toString() ?? 'Failed to assign class.');
        }
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final missingRpc = msg.contains('42883') ||
            msg.contains('pgrst202') ||
            msg.contains('could not find the function');
        if (!missingRpc) {
          debugPrint('[HalaqahService] Assign teacher error: $e');
          rethrow;
        }
        await client
            .from('halaqahs')
            .update({'teacher_id': teacherId})
            .eq('id', halaqahId)
            .select('id')
            .single();
        await client
            .from('profiles')
            .update({
              'halaqah_id': halaqahId,
              'halaqah_name': targetName,
            })
            .eq('id', teacherId)
            .select('id')
            .single();
      }
    }

    for (int i = 0; i < _halaqahs.length; i++) {
      final existing = _halaqahs[i];
      if (existing.id == halaqahId) {
        _halaqahs[i] = existing.copyWith(
          teacherId: teacherId,
          teacherName: teacherName,
        );
      }
    }
    halaqahsNotifier.value = List.from(_halaqahs);
    await _saveToCache();
    await fetchHalaqahs();
    return true;
  }

  /// Remove a teacher from their assigned study circle.
  Future<bool> unassignTeacher(String teacherId) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }

    final client = SupabaseService.instance.client;
    if (client != null && _isValidUuid(teacherId)) {
      try {
        final rpcRes = await client.rpc(
          'admin_assign_teacher_halaqah',
          params: {
            'p_teacher_id': teacherId,
            'p_halaqah_id': null,
          },
        );
        if (rpcRes is Map && rpcRes['success'] == false) {
          throw Exception(
              rpcRes['message']?.toString() ?? 'Failed to unassign teacher.');
        }
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final missingRpc = msg.contains('42883') ||
            msg.contains('pgrst202') ||
            msg.contains('could not find the function');
        if (!missingRpc) {
          debugPrint('[HalaqahService] Unassign teacher error: $e');
          rethrow;
        }
        await client
            .from('halaqahs')
            .update({'teacher_id': null}).eq('teacher_id', teacherId);
        await client
            .from('profiles')
            .update({'halaqah_id': null, 'halaqah_name': null})
            .eq('id', teacherId)
            .select('id')
            .single();
      }
    }

    for (int i = 0; i < _halaqahs.length; i++) {
      final existing = _halaqahs[i];
      if (existing.teacherId == teacherId) {
        _halaqahs[i] = Halaqah(
          id: existing.id,
          name: existing.name,
          teacherId: null,
          teacherName: 'Unassigned',
          description: existing.description,
          schedule: existing.schedule,
          studentCount: existing.studentCount,
          createdAt: existing.createdAt,
        );
      }
    }
    halaqahsNotifier.value = List.from(_halaqahs);
    await _saveToCache();
    await fetchHalaqahs();
    return true;
  }

  /// Clear cached halaqahs on sign-out.
  Future<void> clearOnLogout() async {
    final uid = _uid;
    _halaqahs.clear();
    _cacheLoaded = false;
    halaqahsNotifier.value = [];
    if (uid.isNotEmpty) {
      await LocalStorageService.instance.removeUserCache(uid, 'halaqahs');
    }
    await LocalStorageService.instance.remove('cached_halaqahs');
  }

  /// Get halaqah name by id.
  String getHalaqahName(String? halaqahId) {
    if (halaqahId == null) return 'Unassigned';
    final match = _halaqahs.where((h) => h.id == halaqahId);
    return match.isNotEmpty ? match.first.name : 'Class';
  }
}
