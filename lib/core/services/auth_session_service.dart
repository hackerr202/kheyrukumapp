import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../localization/locale_notifier.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';
import 'offline_sync_service.dart';
import 'push_notification_service.dart';
import 'storage_service.dart';
import 'supabase_service.dart';

/// Centralized session service managing user identity, role, and assigned class/halaqah.
class AuthSessionService {
  AuthSessionService._();

  static final AuthSessionService instance = AuthSessionService._();

  static const String _lastUidKey = 'last_authenticated_uid';
  final ValueNotifier<String> roleNotifier = ValueNotifier<String>('parent');
  final ValueNotifier<String?> selectedChildIdNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<String?> selectedHalaqahIdNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<List<Map<String, String>>> assignedHalaqahsNotifier =
      ValueNotifier<List<Map<String, String>>>(const []);

  void selectChild(String? studentId) {
    final trimmed = studentId?.trim();
    selectedChildIdNotifier.value =
        (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  }

  void selectHalaqah(String? halaqahId) {
    final trimmed = halaqahId?.trim();
    selectedHalaqahIdNotifier.value =
        (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  }

  String _userId = '';
  String _userName = '';
  String _userEmail = '';
  String _userPhone = '';
  String? _avatarUrl;
  String _assignedHalaqahId = '';
  String _assignedHalaqahName = '';

  String get currentRole => roleNotifier.value;
  String get userId => _userId;
  String get userName =>
      _userName.isNotEmpty ? _userName : (_userEmail.isNotEmpty ? _userEmail : 'User');
  String get userEmail => _userEmail;
  String get userPhone => _userPhone;
  String? get avatarUrl => _avatarUrl;
  List<Map<String, String>> get assignedHalaqahs =>
      List.unmodifiable(assignedHalaqahsNotifier.value);

  Map<String, String>? get _activeAssignedHalaqah {
    final list = assignedHalaqahsNotifier.value;
    if (list.isEmpty) return null;
    final selId = selectedHalaqahIdNotifier.value;
    if (selId != null && selId.isNotEmpty) {
      for (final h in list) {
        if (h['id'] == selId) return h;
      }
    }
    return list.first;
  }

  String get assignedHalaqahId {
    final active = _activeAssignedHalaqah;
    if (active != null && (active['id'] ?? '').isNotEmpty) {
      return active['id']!;
    }
    return _assignedHalaqahId;
  }

  String get assignedHalaqahName {
    final active = _activeAssignedHalaqah;
    if (active != null && (active['name'] ?? '').isNotEmpty) {
      return active['name']!;
    }
    return _assignedHalaqahName.isNotEmpty ? _assignedHalaqahName : 'Assigned Class';
  }

  bool get isSuperAdmin => currentRole == 'superadmin';
  bool get isAdmin => currentRole == 'admin' || currentRole == 'superadmin';
  bool get isTeacher => currentRole == 'teacher';
  bool get isParent => currentRole == 'parent';
  bool get canAccessPayments => isSuperAdmin || isParent;
  bool get isAuthenticated =>
      _userId.isNotEmpty || SupabaseService.instance.isAuthenticated;

  Future<void> _saveCachedProfile({bool isSuspended = false}) async {
    if (_userId.isEmpty) return;
    if (!isSuspended) {
      await LocalStorageService.instance.saveString(_lastUidKey, _userId);
    }
    await LocalStorageService.instance.saveUserJsonMap(_userId, 'profile', {
      'id': _userId,
      'full_name': _userName,
      'email': _userEmail,
      'phone': _userPhone,
      'avatar_url': _avatarUrl,
      'role': roleNotifier.value,
      'halaqah_id': _assignedHalaqahId,
      'halaqah_name': _assignedHalaqahName,
      'assigned_halaqahs': assignedHalaqahsNotifier.value,
      'is_suspended': isSuspended,
      'cached_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> _applyCachedProfileMap(
    String uid,
    Map<String, dynamic>? cached, {
    String? authEmail,
  }) async {
    if (cached == null) return false;
    if (cached['is_suspended'] == true) {
      await _wipeSuspendedUser(uid);
      return false;
    }

    _userId = cached['id']?.toString() ?? uid;
    _userName = cached['full_name']?.toString() ?? _userName;
    _userEmail = cached['email']?.toString() ?? authEmail ?? _userEmail;
    _userPhone = cached['phone']?.toString() ?? _userPhone;
    _avatarUrl = cached['avatar_url']?.toString();
    final role = (cached['role'] ?? 'parent').toString().toLowerCase().trim();
    roleNotifier.value =
        ['superadmin', 'admin', 'teacher', 'parent'].contains(role)
            ? role
            : 'parent';
    _assignedHalaqahId = cached['halaqah_id']?.toString() ?? '';
    _assignedHalaqahName = cached['halaqah_name']?.toString() ?? '';
    final rawList = cached['assigned_halaqahs'];
    final parsedList = <Map<String, String>>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          final id = item['id']?.toString().trim() ?? '';
          final name = item['name']?.toString().trim() ?? '';
          final shift = (item['shift']?.toString().trim() ?? 'morning').toLowerCase();
          if (id.isNotEmpty && name.isNotEmpty) {
            parsedList.add({
              'id': id,
              'name': name,
              'shift': shift == 'afternoon' ? 'afternoon' : 'morning',
            });
          }
        }
      }
    }
    if (parsedList.isEmpty &&
        _assignedHalaqahId.isNotEmpty &&
        _assignedHalaqahName.isNotEmpty) {
      parsedList.add({
        'id': _assignedHalaqahId,
        'name': _assignedHalaqahName,
        'shift': 'morning',
      });
    }
    assignedHalaqahsNotifier.value = parsedList;
    if (selectedHalaqahIdNotifier.value == null && parsedList.isNotEmpty) {
      selectedHalaqahIdNotifier.value = parsedList.first['id'];
    }

    // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
    roleNotifier.notifyListeners();
    return true;
  }

  /// Fast disk-only profile restore for instant cold-start before Supabase finishes
  /// initializing or when offline. Never performs network I/O.
  Future<bool> loadCachedProfileForLastUser() async {
    final user = SupabaseService.instance.currentUser;
    final uid = (user?.id ??
            await LocalStorageService.instance.getString(_lastUidKey) ??
            '')
        .trim();
    if (uid.isEmpty) return false;

    final cached =
        await LocalStorageService.instance.getUserJsonMap(uid, 'profile');
    return _applyCachedProfileMap(uid, cached, authEmail: user?.email);
  }

  /// Restores user session metadata from encrypted-path user-scoped cache when
  /// offline or experiencing startup timeout. Blocks locally cached suspended users.
  Future<bool> loadCachedProfileForCurrentUser() async {
    final user = SupabaseService.instance.currentUser;
    if (user == null) {
      clearSession();
      return false;
    }

    final cached =
        await LocalStorageService.instance.getUserJsonMap(user.id, 'profile');
    return _applyCachedProfileMap(user.id, cached, authEmail: user.email);
  }

  Future<void> _wipeSuspendedUser(String uid) async {
    clearSession();
    try {
      await LocalStorageService.instance.remove(_lastUidKey);
      await OfflineSyncService.instance.clearForUser(uid);
      await LocalStorageService.instance.clearUserCaches(uid);
    } catch (_) {}
    try {
      await SupabaseService.instance.signOut();
    } catch (_) {}
  }

  /// Synchronize identity and role from Supabase `public.profiles`, or
  /// cleanly fall back to cached user profile when offline.
  /// Always revokes access immediately if `is_suspended == true`.
  Future<bool> syncFromSupabaseProfile() async {
    final user = SupabaseService.instance.currentUser;
    if (user == null) {
      clearSession();
      return false;
    }

    _userId = user.id;
    _userEmail = user.email ?? _userEmail;

    if (!ConnectivityService.instance.isOnline) {
      return await loadCachedProfileForCurrentUser();
    }

    try {
      final profile = await SupabaseService.instance.getUserProfile();
      if (profile == null) {
        if (!ConnectivityService.instance.isOnline ||
            !await ConnectivityService.instance.checkNow()) {
          return await loadCachedProfileForCurrentUser();
        }
        debugPrint(
            '[AuthSessionService] No Supabase profile row found for $_userId');
        return false;
      }

      if (profile['is_suspended'] == true) {
        await _wipeSuspendedUser(user.id);
        return false;
      }

      _userId = profile['id']?.toString() ?? _userId;
      _userName = profile['full_name']?.toString() ?? _userName;
      _userEmail = profile['email']?.toString() ?? _userEmail;
      _userPhone = profile['phone']?.toString() ?? _userPhone;
      _avatarUrl = profile['avatar_url']?.toString();
      final role =
          (profile['role'] ?? 'parent').toString().toLowerCase().trim();
      roleNotifier.value =
          ['superadmin', 'admin', 'teacher', 'parent'].contains(role)
              ? role
              : 'parent';

      _assignedHalaqahId = profile['halaqah_id']?.toString() ?? '';
      _assignedHalaqahName = profile['halaqah_name']?.toString() ?? '';

      final loadedClasses = <Map<String, String>>[];
      if (roleNotifier.value == 'teacher') {
        try {
          final client = SupabaseService.instance.client;
          final rows = await client
              ?.from('halaqahs')
              .select('id, name, shift')
              .eq('teacher_id', _userId)
              .order('shift', ascending: true)
              .order('name', ascending: true);
          if (rows is List) {
            for (final item in rows) {
              if (item is Map) {
                final hid = item['id']?.toString().trim() ?? '';
                final hname = item['name']?.toString().trim() ?? '';
                final hshift =
                    (item['shift']?.toString().trim() ?? 'morning').toLowerCase();
                if (hid.isNotEmpty && hname.isNotEmpty) {
                  loadedClasses.add({
                    'id': hid,
                    'name': hname,
                    'shift': hshift == 'afternoon' ? 'afternoon' : 'morning',
                  });
                }
              }
            }
          }
          if (loadedClasses.isEmpty && _assignedHalaqahId.isNotEmpty) {
            final singleRow = await client
                ?.from('halaqahs')
                .select('id, name, shift')
                .eq('id', _assignedHalaqahId)
                .maybeSingle();
            if (singleRow != null) {
              final hid = singleRow['id']?.toString().trim() ?? '';
              final hname = singleRow['name']?.toString().trim() ?? '';
              final hshift =
                  (singleRow['shift']?.toString().trim() ?? 'morning')
                      .toLowerCase();
              if (hid.isNotEmpty && hname.isNotEmpty) {
                loadedClasses.add({
                  'id': hid,
                  'name': hname,
                  'shift': hshift == 'afternoon' ? 'afternoon' : 'morning',
                });
              }
            }
          }
        } catch (e) {
          debugPrint(
              '[AuthSessionService] Error looking up teacher classes: $e');
        }
      }
      if (loadedClasses.isEmpty &&
          _assignedHalaqahId.isNotEmpty &&
          _assignedHalaqahName.isNotEmpty) {
        loadedClasses.add({
          'id': _assignedHalaqahId,
          'name': _assignedHalaqahName,
          'shift': 'morning',
        });
      }
      if (loadedClasses.isNotEmpty) {
        _assignedHalaqahId = loadedClasses.first['id'] ?? _assignedHalaqahId;
        _assignedHalaqahName =
            loadedClasses.first['name'] ?? _assignedHalaqahName;
      }
      assignedHalaqahsNotifier.value = loadedClasses;
      final currentSel = selectedHalaqahIdNotifier.value;
      if (currentSel == null ||
          !loadedClasses.any((c) => c['id'] == currentSel)) {
        selectedHalaqahIdNotifier.value =
            loadedClasses.isNotEmpty ? loadedClasses.first['id'] : null;
      }

      await _saveCachedProfile(isSuspended: false);

      final serverLang =
          profile['preferred_language']?.toString().toLowerCase().trim() ?? '';
      final localLang = LocaleNotifier.instance.value.languageCode;
      if (serverLang != localLang) {
        unawaited(
          LocaleNotifier.instance.syncPreferredLanguageToProfile(localLang),
        );
      }

      // Always notify listeners even if the role string remained identical (e.g. account switch).
      // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
      roleNotifier.notifyListeners();

      unawaited(() async {
        try {
          await PushNotificationService.instance.registerDeviceToken();
          await PushNotificationService.instance
              .syncRoleSubscription(roleNotifier.value);
        } catch (e) {
          debugPrint('[AuthSessionService] Push registration note: $e');
        }
      }());
      return true;
    } catch (e) {
      debugPrint('[AuthSessionService] Error loading profile: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        return await loadCachedProfileForCurrentUser();
      }
      return false;
    }
  }

  /// Apply authenticated session credentials locally without duplicating cloud pushes.
  void setRole(
    String role, {
    String? userId,
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    String? halaqahId,
    String? halaqahName,
  }) {
    final cleanRole = role.toLowerCase().trim();
    if (!['superadmin', 'admin', 'teacher', 'parent'].contains(cleanRole)) return;

    if (userId != null) _userId = userId;
    if (name != null) _userName = name;
    if (email != null) _userEmail = email;
    if (phone != null) _userPhone = phone;
    if (avatarUrl != null) _avatarUrl = avatarUrl;
    if (halaqahId != null) _assignedHalaqahId = halaqahId;
    if (halaqahName != null) _assignedHalaqahName = halaqahName;

    roleNotifier.value = cleanRole;
    // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
    roleNotifier.notifyListeners();
  }

  /// Clear session completely upon user sign out and always notify UI listeners.
  void clearSession() {
    _userId = '';
    _userName = '';
    _userEmail = '';
    _userPhone = '';
    _avatarUrl = null;
    _assignedHalaqahId = '';
    _assignedHalaqahName = '';
    roleNotifier.value = 'parent';
    selectedChildIdNotifier.value = null;
    selectedHalaqahIdNotifier.value = null;
    assignedHalaqahsNotifier.value = const [];
    unawaited(LocalStorageService.instance.remove(_lastUidKey));
    // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
    roleNotifier.notifyListeners();
    StorageService.clearSignedUrlCache();
  }

  /// Update user details
  void updateDetails({
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    String? halaqahId,
    String? halaqahName,
  }) {
    if (name != null) _userName = name;
    if (email != null) _userEmail = email;
    if (phone != null) _userPhone = phone;
    if (avatarUrl != null) _avatarUrl = avatarUrl;
    if (halaqahId != null) _assignedHalaqahId = halaqahId;
    if (halaqahName != null) _assignedHalaqahName = halaqahName;
    // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
    roleNotifier.notifyListeners();
  }

  /// Update the signed-in user's full name and phone number in `public.profiles`
  /// and broadcast immediately to all listeners.
  Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();
    if (cleanName.isEmpty) {
      throw Exception('Full name cannot be empty.');
    }
    final client = SupabaseService.instance.client;
    final uid = SupabaseService.instance.currentUser?.id ?? _userId;
    if (client == null || uid.isEmpty) {
      throw Exception('Please sign in to update your profile.');
    }

    await client.from('profiles').update({
      'full_name': cleanName,
      'phone': cleanPhone,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);

    updateDetails(name: cleanName, phone: cleanPhone);
    await _saveCachedProfile(isSuspended: false);
  }

  /// Update or remove the signed-in user's avatar URL in `public.profiles`
  /// and invalidate the stale signed URL cache entry.
  Future<void> updateAvatarUrl(String? avatarUrl) async {
    final client = SupabaseService.instance.client;
    final uid = SupabaseService.instance.currentUser?.id ?? _userId;
    if (client == null || uid.isEmpty) {
      throw Exception('Please sign in to update your profile photo.');
    }

    final previousUrl = _avatarUrl;
    await client.from('profiles').update({
      'avatar_url': avatarUrl,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);

    StorageService.invalidateSignedUrl(previousUrl);
    _avatarUrl = avatarUrl;
    // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
    roleNotifier.notifyListeners();
    await _saveCachedProfile(isSuspended: false);
  }

  /// Update the signed-in user's Supabase Auth password.
  Future<void> changePassword(String newPassword) async {
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    if (newPassword.length < 6) {
      throw Exception('Password must be at least 6 characters.');
    }
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) {
      throw Exception('Please sign in to change your password.');
    }
    await client.auth.updateUser(UserAttributes(password: newPassword));
  }
}
