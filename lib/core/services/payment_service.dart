import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../localization/locale_notifier.dart';
import '../localization/notification_templates.dart';
import '../models/payment.dart';
import '../models/student.dart';
import '../utils/json_parsers.dart';
import 'auth_session_service.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';
import 'notification_center_service.dart';
import 'offline_sync_service.dart';
import 'push_notification_service.dart';
import 'storage_service.dart';
import 'student_service.dart';
import 'supabase_service.dart';

/// Payment & Tuition Service backed by Supabase `monthly_payments`
/// with user-scoped offline caching, offline receipt staging/queuing,
/// and strict online-only guards on admin approvals & rejections.
class PaymentService {
  PaymentService._();

  static final PaymentService instance = PaymentService._();

  static const String receiptsBucket = StorageService.paymentReceiptsBucket;

  static const String _selectColumns =
      '*, student:students!student_id(full_name), parent:profiles!parent_id(full_name, email)';

  static const List<CenterPaymentChannel> _defaultChannels = [
    CenterPaymentChannel(
      id: 'cbe',
      labelKey: 'cbeBankName',
      accountName: 'Kheyrukum Islamic Center',
      accountNumber: '1000123456789',
      displayOrder: 1,
    ),
    CenterPaymentChannel(
      id: 'telebirr',
      labelKey: 'telebirrAccountLabel',
      accountName: 'Kheyrukum Islamic Center',
      accountNumber: '+251 91 123 4567',
      displayOrder: 2,
    ),
  ];

  final List<MonthlyPayment> _payments = [];
  final Map<String, List<MonthlyPayment>> _paymentsByStudent = {};
  final Map<String, String> _reviewerNamesById = {};
  final ValueNotifier<List<CenterPaymentChannel>> paymentChannelsNotifier =
      ValueNotifier<List<CenterPaymentChannel>>(_defaultChannels);
  bool _cacheLoaded = false;
  DateTime? _lastLocalMutationAt;
  final StreamController<List<MonthlyPayment>> _paymentsController =
      StreamController<List<MonthlyPayment>>.broadcast();
  RealtimeChannel? _channel;
  Timer? _realtimeDebounce;

  Stream<List<MonthlyPayment>> get paymentsStream => _paymentsController.stream;
  List<MonthlyPayment> get allPayments => List.unmodifiable(_payments);

  List<MonthlyPayment> getPaymentsForStudent(String studentId) =>
      _paymentsByStudent[studentId] ?? const [];

  String get _uid => AuthSessionService.instance.userId.isNotEmpty
      ? AuthSessionService.instance.userId
      : (SupabaseService.instance.currentUser?.id ?? '');

  void _rebuildStudentIndex() {
    _paymentsByStudent.clear();
    for (final p in _payments) {
      if (p.studentId.isNotEmpty) {
        (_paymentsByStudent[p.studentId] ??= []).add(p);
      }
    }
  }

  void _emit() {
    _rebuildStudentIndex();
    if (!_paymentsController.isClosed) {
      _paymentsController.add(List.from(_payments));
    }
  }

  void _markLocalMutation() {
    _lastLocalMutationAt = DateTime.now();
  }

  Future<void> _saveToCache() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    await LocalStorageService.instance.saveUserJsonList(
      uid,
      'payments',
      _payments.map((p) => p.toJson()).toList(),
    );
  }

  void _applyPendingPaymentOverlays() {
    final pending = OfflineSyncService.instance
        .pendingMutationsForEntity(OfflineEntityTypes.paymentReceipt);
    for (final mut in pending) {
      final p = mut.payload;
      final paymentId = p['id']?.toString() ?? mut.id;
      final idx = _payments.indexWhere((row) => row.id == paymentId);
      if (idx == -1) continue;
      final existing = _payments[idx];
      final localReceipt = (mut.localMediaPath != null &&
              mut.localMediaPath!.trim().isNotEmpty)
          ? 'local://${mut.localMediaPath}'
          : (p['receipt_url']?.toString() ?? existing.receiptUrl);
      _payments[idx] = existing.copyWith(
        status: p['status']?.toString() ?? 'submitted',
        receiptUrl: localReceipt,
        rejectionReason: null,
        submittedAt:
            JsonParsers.asNullableDateTime(p['submitted_at']) ?? mut.createdAt,
        notes: p['notes']?.toString() ?? existing.notes,
      );
    }
  }

  Future<void> _loadFromCache() async {
    if (_cacheLoaded) return;
    if (!AuthSessionService.instance.canAccessPayments) return;
    final uid = _uid;
    if (uid.isEmpty) return;
    _cacheLoaded = true;
    try {
      final cached =
          await LocalStorageService.instance.getUserJsonList(uid, 'payments');
      if (cached.isNotEmpty && _payments.isEmpty) {
        for (final item in cached) {
          _payments.add(MonthlyPayment.fromJson(item));
        }
      }
      final cachedChannels = await LocalStorageService.instance
          .getUserJsonList(uid, 'payment_channels');
      if (cachedChannels.isNotEmpty) {
        paymentChannelsNotifier.value = cachedChannels
            .map((c) => CenterPaymentChannel.fromJson(c))
            .toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      }
      _applyPendingPaymentOverlays();
      _emit();
    } catch (e) {
      debugPrint('[PaymentService] Cache load note: $e');
    }
  }

  Future<void> refreshAndSubscribe() async {
    await _loadFromCache();
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    await Future.wait([
      refresh(),
      fetchPaymentChannels(),
    ]);
    try {
      final oldCh = _channel;
      _channel = null;
      if (oldCh != null) {
        await client.removeChannel(oldCh);
      }
      _channel = client
          .channel('public:monthly_payments')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'monthly_payments',
            callback: (payload) => _handleRealtimeChange(payload),
          )
          .subscribe();
    } catch (e) {
      debugPrint('[PaymentService] Realtime subscription error: $e');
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
      } catch (e) {
        debugPrint('[PaymentService] removeChannel note: $e');
      }
    }
    _payments.clear();
    _paymentsByStudent.clear();
    _reviewerNamesById.clear();
    _lastLocalMutationAt = null;
    paymentChannelsNotifier.value = _defaultChannels;
    _cacheLoaded = false;
    _emit();
    if (uid.isNotEmpty) {
      await LocalStorageService.instance.removeUserCache(uid, 'payments');
      await LocalStorageService.instance
          .removeUserCache(uid, 'payment_channels');
    }
    await LocalStorageService.instance.remove('cached_payments');
  }

  Future<void> fetchPaymentChannels() async {
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;
    try {
      final res = await client
          .from('center_payment_channels')
          .select('id, label_key, account_name, account_number, display_order')
          .order('display_order', ascending: true);
      if (res is List && res.isNotEmpty) {
        final channels = res
            .whereType<Map>()
            .map((r) =>
                CenterPaymentChannel.fromJson(Map<String, dynamic>.from(r)))
            .where((c) => c.accountNumber.trim().isNotEmpty)
            .toList();
        if (channels.isNotEmpty) {
          paymentChannelsNotifier.value = channels;
          final uid = _uid;
          if (uid.isNotEmpty) {
            await LocalStorageService.instance.saveUserJsonList(
              uid,
              'payment_channels',
              channels.map((c) => c.toJson()).toList(),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[PaymentService] fetchPaymentChannels note: $e');
    }
  }

  Future<void> savePaymentChannelList(
    List<CenterPaymentChannel> channels,
  ) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) throw Exception('Not connected to the server.');

    final existingById = <String, CenterPaymentChannel>{
      for (final ch in paymentChannelsNotifier.value) ch.id: ch,
    };

    final sanitized = <CenterPaymentChannel>[];
    for (var i = 0; i < channels.length; i++) {
      final ch = channels[i];
      final cleanId = ch.id.trim();
      final cleanLabel = ch.labelKey.trim();
      final cleanNum = ch.accountNumber.trim();
      if (cleanId.isEmpty || cleanLabel.isEmpty || cleanNum.isEmpty) {
        continue;
      }
      final cleanAccName = ch.accountName.trim().isNotEmpty
          ? ch.accountName.trim()
          : (existingById[cleanId]?.accountName ?? 'Kheyrukum Islamic Center');
      sanitized.add(
        CenterPaymentChannel(
          id: cleanId,
          labelKey: cleanLabel,
          accountName: cleanAccName,
          accountNumber: cleanNum,
          displayOrder: i + 1,
        ),
      );
    }

    if (sanitized.isEmpty) {
      throw Exception('At least one bank account is required.');
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final uid = AuthSessionService.instance.userId;
    final rows = sanitized
        .map(
          (ch) => {
            'id': ch.id,
            'label_key': ch.labelKey,
            'account_name': ch.accountName,
            'account_number': ch.accountNumber,
            'display_order': ch.displayOrder,
            'updated_at': nowIso,
            if (uid.isNotEmpty) 'updated_by': uid,
          },
        )
        .toList();

    await client
        .from('center_payment_channels')
        .upsert(rows, onConflict: 'id');

    final keptIds = sanitized.map((c) => c.id).toSet();
    final removedIds =
        existingById.keys.where((id) => !keptIds.contains(id)).toList();
    if (removedIds.isNotEmpty) {
      await client
          .from('center_payment_channels')
          .delete()
          .inFilter('id', removedIds);
    }

    paymentChannelsNotifier.value = sanitized;
    if (_uid.isNotEmpty) {
      await LocalStorageService.instance.saveUserJsonList(
        _uid,
        'payment_channels',
        sanitized.map((c) => c.toJson()).toList(),
      );
    }
  }

  Future<void> savePaymentChannels({
    required String cbeNumber,
    required String telebirrNumber,
  }) async {
    final cleanCbe = cbeNumber.trim();
    final cleanTelebirr = telebirrNumber.trim();
    if (cleanCbe.isEmpty || cleanTelebirr.isEmpty) {
      throw Exception('Both account numbers are required.');
    }

    final existing = paymentChannelsNotifier.value;
    CenterPaymentChannel? findExisting(String id) {
      for (final c in existing) {
        if (c.id == id) return c;
      }
      return null;
    }

    await savePaymentChannelList([
      CenterPaymentChannel(
        id: 'cbe',
        labelKey: 'cbeBankName',
        accountName:
            findExisting('cbe')?.accountName ?? 'Kheyrukum Islamic Center',
        accountNumber: cleanCbe,
        displayOrder: 1,
      ),
      CenterPaymentChannel(
        id: 'telebirr',
        labelKey: 'telebirrAccountLabel',
        accountName:
            findExisting('telebirr')?.accountName ?? 'Kheyrukum Islamic Center',
        accountNumber: cleanTelebirr,
        displayOrder: 2,
      ),
    ]);
  }

  /// Reload all payments visible to the current user (preserving pending offline receipts).
  Future<void> refresh({bool includeChannels = false}) async {
    await _loadFromCache();
    if (!AuthSessionService.instance.canAccessPayments) {
      _payments.clear();
      _emit();
      return;
    }
    final client = SupabaseService.instance.client;
    if (client == null || SupabaseService.instance.currentUser == null) return;
    if (!ConnectivityService.instance.isOnline) return;
    if (includeChannels) {
      unawaited(fetchPaymentChannels());
    }
    try {
      final res = await client
          .from('monthly_payments')
          .select(_selectColumns)
          .order('created_at', ascending: false)
          .limit(500);
      if (res is List) {
        _payments
          ..clear()
          ..addAll(
            res.map((e) => _fromRow(Map<String, dynamic>.from(e as Map))),
          );
        _applyPendingPaymentOverlays();
        _emit();
        await _saveToCache();
        unawaited(_hydrateMissingReviewerNames());
      }
    } catch (e) {
      debugPrint('[PaymentService] Failed to load payments: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
    }
  }

  Future<void> _hydrateMissingReviewerNames() async {
    final client = SupabaseService.instance.client;
    if (client == null) return;
    final missingIds = _payments
        .where((p) =>
            p.displayReviewerName == null &&
            MonthlyPayment.looksLikeUuid(p.reviewedBy))
        .map((p) => p.reviewedBy!.trim())
        .toSet()
        .toList();
    if (missingIds.isEmpty) return;

    var updated = false;
    try {
      final rpcRes = await client.rpc(
        'get_conversation_participant_names',
        params: {'p_user_ids': missingIds},
      );
      if (rpcRes is List) {
        for (final r in rpcRes) {
          if (r is! Map) continue;
          final id = r['id']?.toString().trim() ?? '';
          final name = r['full_name']?.toString().trim() ?? '';
          if (id.isNotEmpty && name.isNotEmpty) {
            _reviewerNamesById[id] = name;
          }
        }
      }
    } catch (e) {
      debugPrint('[PaymentService] Reviewer name hydration note: $e');
    }

    if (_reviewerNamesById.isEmpty) return;
    for (var i = 0; i < _payments.length; i++) {
      final p = _payments[i];
      if (p.displayReviewerName == null && p.reviewedBy != null) {
        final resolved = _reviewerNamesById[p.reviewedBy!.trim()];
        if (resolved != null && resolved.isNotEmpty) {
          _payments[i] = p.copyWith(verifiedByName: resolved);
          updated = true;
        }
      }
    }
    if (updated) {
      _emit();
      await _saveToCache();
    }
  }

  MonthlyPayment _fromRow(Map<String, dynamic> row) {
    final student = JsonParsers.asMap(row['student']);
    final parent = JsonParsers.asMap(row['parent']);
    final json = Map<String, dynamic>.from(row);
    json['month'] = row['month_year'] ?? row['month'];
    if (student != null && student['full_name'] != null) {
      json['student_name'] = student['full_name'];
    }
    if (parent != null) {
      if (parent['full_name'] != null) json['parent_name'] = parent['full_name'];
      if (parent['email'] != null) json['parent_email'] = parent['email'];
    }
    final existingName = json['verified_by_name']?.toString().trim() ?? '';
    final reviewedBy = json['reviewed_by']?.toString().trim() ?? '';
    if (existingName.isEmpty &&
        reviewedBy.isNotEmpty &&
        _reviewerNamesById.containsKey(reviewedBy)) {
      json['verified_by_name'] = _reviewerNamesById[reviewedBy];
    }
    return MonthlyPayment.fromJson(json);
  }

  void _scheduleRefresh() {
    _realtimeDebounce?.cancel();
    _realtimeDebounce = Timer(const Duration(milliseconds: 1500), () {
      if (SupabaseService.instance.currentUser != null) {
        refresh();
      }
    });
  }

  Future<void> _handleRealtimeChange(PostgresChangePayload payload) async {
    final userId = AuthSessionService.instance.userId;
    final isSuperAdmin = AuthSessionService.instance.isSuperAdmin;
    final newRow = payload.newRecord;
    final oldRow = payload.oldRecord;

    if (payload.eventType == PostgresChangeEvent.delete) {
      final id = oldRow['id']?.toString();
      _payments.removeWhere((p) => p.id == id);
      _emit();
      await _saveToCache();
      return;
    }

    final oldStatus = oldRow['status']?.toString();
    final newStatus = newRow['status']?.toString();
    final parentId = newRow['parent_id']?.toString();

    final recentMutation = _lastLocalMutationAt != null &&
        DateTime.now().difference(_lastLocalMutationAt!) <
            const Duration(seconds: 3);
    if (!recentMutation) {
      _scheduleRefresh();
    }

    if (oldStatus == newStatus &&
        payload.eventType == PostgresChangeEvent.update) {
      return;
    }
    final month = newRow['month_year']?.toString() ?? '';
    final amount = newRow['amount']?.toString() ?? '';

    if (!isSuperAdmin &&
        AuthSessionService.instance.isParent &&
        parentId == userId) {
      if (payload.eventType == PostgresChangeEvent.insert) {
        if (!PushNotificationService.instance.isFirebaseReady) {
          _notify(
            'Monthly Tuition Fee Due 💳',
            'A tuition invoice for $month ($amount ETB) has been issued.',
            'payment_reminder',
          );
        }
      } else if (newStatus == 'approved') {
        _notify(
          'Payment Approved ✅',
          'Your payment for $month has been verified and approved.',
          'payment_approval',
        );
      } else if (newStatus == 'rejected') {
        final reason = newRow['rejection_reason']?.toString() ?? '';
        _notify(
          'Payment Rejected ❌',
          'Payment for $month could not be verified. Reason: "$reason".',
          'payment_overdue',
        );
      }
    } else if (isSuperAdmin && newStatus == 'submitted') {
      _notify(
        'Payment Receipt Received 📥',
        'A parent submitted a receipt for $month. Review required.',
        'payment_approval',
      );
    }
  }

  void _notify(String title, String body, String type) {
    PushNotificationService.instance.showNotification(
      title: title,
      body: body,
      payload: type,
      type: type,
    );
  }

  void _requireSuperAdmin() {
    if (!AuthSessionService.instance.isSuperAdmin) {
      throw Exception(
        'Access Denied: Only Super Administrators can manage tuition payments.',
      );
    }
  }

  /// Superadmin updates a student's billing start date & sponsorship tier.
  Future<void> updateStudentSponsorship({
    required Student student,
    required String sponsorshipType,
    double? monthlyTuitionAmount,
    double? sponsoredDiscountAmount,
    DateTime? enrollmentDate,
  }) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) throw Exception('Not connected to the server.');
    final cleanSponsor = Student.normalizeSponsorshipType(sponsorshipType);
    final nextEnrollment = enrollmentDate ?? student.enrollmentDate;
    final nextTuition = monthlyTuitionAmount ?? student.monthlyTuitionAmount;
    final nextDiscount = cleanSponsor == 'full'
        ? nextTuition
        : (cleanSponsor == 'partial'
            ? (sponsoredDiscountAmount ?? student.sponsoredDiscountAmount)
            : 0.0);

    await client.from('students').update({
      'enrollment_date': nextEnrollment.toIso8601String().substring(0, 10),
      'sponsorship_type': cleanSponsor,
      'monthly_tuition_amount': nextTuition,
      'sponsored_discount_amount': nextDiscount,
    }).eq('id', student.id);

    await StudentService.instance.fetchStudentsFromCloud();
  }

  /// Superadmin issues a monthly tuition fee invoice for a student (online required).
  Future<MonthlyPayment?> createPaymentInvoice({
    required String studentId,
    required String studentName,
    required String parentId,
    required String parentName,
    required String parentEmail,
    required String month,
    required double amount,
    required DateTime dueDate,
    required DateTime feeStartDate,
    String calendarType = 'gregorian',
    String? ethiopianMonthLabel,
    String sponsorshipType = 'none',
    double? baseAmount,
    double sponsorshipAmount = 0.0,
    double registrationFee = 0.0,
    String feeType = 'monthly',
    DateTime? studentEnrollmentDate,
    bool syncStudentBilling = false,
  }) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) throw Exception('Not connected to the server.');
    if (parentId.isEmpty) {
      throw Exception('$studentName has no linked parent account yet.');
    }
    if (amount <= 0) {
      throw Exception('Fee amount must be greater than zero.');
    }

    final cleanCal = calendarType.toLowerCase() == 'ethiopian'
        ? 'ethiopian'
        : 'gregorian';
    final cleanSponsor = Student.normalizeSponsorshipType(sponsorshipType);
    final effectiveBase = baseAmount ?? (amount + sponsorshipAmount);

    _markLocalMutation();
    final res = await client
        .from('monthly_payments')
        .insert({
          'parent_id': parentId,
          'student_id': studentId,
          'month_year': month,
          'amount': amount,
          'due_date': dueDate.toIso8601String().substring(0, 10),
          'fee_start_date': feeStartDate.toIso8601String().substring(0, 10),
          'status': 'pending',
          'calendar_type': cleanCal,
          if (ethiopianMonthLabel != null &&
              ethiopianMonthLabel.trim().isNotEmpty)
            'ethiopian_month_label': ethiopianMonthLabel.trim(),
          'sponsorship_type': cleanSponsor,
          'base_amount': effectiveBase,
          'sponsorship_amount': sponsorshipAmount,
          'registration_fee': registrationFee,
          'fee_type': feeType,
        })
        .select(_selectColumns)
        .single();
    final payment = _fromRow(Map<String, dynamic>.from(res));
    _payments.removeWhere((p) => p.id == payment.id);
    _payments.insert(0, payment);
    _emit();
    await _saveToCache();

    if (syncStudentBilling) {
      unawaited(() async {
        try {
          await client.from('students').update({
            if (studentEnrollmentDate != null)
              'enrollment_date':
                  studentEnrollmentDate.toIso8601String().substring(0, 10),
            'sponsorship_type': cleanSponsor,
            'monthly_tuition_amount': effectiveBase > 0 ? effectiveBase : amount,
            'sponsored_discount_amount': sponsorshipAmount,
          }).eq('id', studentId);
          await StudentService.instance.fetchStudentsFromCloud();
        } catch (e) {
          debugPrint('[PaymentService] Student billing sync note: $e');
        }
      }());
    }

    // Single Source of Truth: inserting into public.notifications triggers the
    // Supabase DB Webhook -> send-push-notification Edge Function once.
    unawaited(() async {
      try {
        await client.from('notifications').insert({
          'user_id': parentId,
          'title': 'Monthly Tuition Fee Due 💳',
          'body':
              'Tuition for $month (${amount.toStringAsFixed(0)} ETB) starting on ${feeStartDate.toLocal().toString().substring(0, 10)} has been issued for $studentName.',
          'type': 'payment_reminder',
          'data': {
            'payment_id': payment.id,
            'student_id': studentId,
            'month': month,
            'fee_start_date': feeStartDate.toIso8601String().substring(0, 10),
            'template_key': 'monthly_tuition_due',
            'params': {
              'student_name': studentName,
              'month': month,
              'amount': amount.toStringAsFixed(0),
              'fee_start_date':
                  feeStartDate.toLocal().toString().substring(0, 10),
            },
          },
        });
      } catch (e) {
        debugPrint('[PaymentService] Notification log error: $e');
      }
    }());

    return payment;
  }

  /// Get payments for a specific parent.
  List<MonthlyPayment> getPaymentsForParent(
    String parentId, {
    String? parentEmail,
  }) {
    return _payments.where((p) {
      if (p.parentId == parentId) return true;
      if (parentEmail != null &&
          parentEmail.isNotEmpty &&
          p.parentEmail.isNotEmpty &&
          p.parentEmail.toLowerCase() == parentEmail.toLowerCase()) {
        return true;
      }
      return false;
    }).toList();
  }

  /// Upload a receipt image to private `payment_receipts` under `<parentId>/<paymentId>/...`.
  Future<String?> uploadReceipt({
    required String paymentId,
    required String fileName,
    required List<int> bytes,
  }) async {
    final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final ownerId = SupabaseService.instance.currentUser?.id ??
        AuthSessionService.instance.userId;
    final cleanOwner = ownerId.isNotEmpty ? ownerId : 'unknown';
    return StorageService.uploadFile(
      bucket: receiptsBucket,
      path:
          '$cleanOwner/$paymentId/${DateTime.now().millisecondsSinceEpoch}_$cleanName',
      bytes: bytes,
    );
  }

  /// Offline-aware receipt upload & submission:
  /// Returns `true` if uploaded and committed online immediately, or `false` if staged
  /// locally and queued for durable auto-sync when connectivity returns.
  Future<bool> submitPaymentReceiptOfflineAware({
    required String paymentId,
    required Uint8List receiptBytes,
    required String fileName,
    String? customNote,
  }) async {
    final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final ownerId = SupabaseService.instance.currentUser?.id ??
        AuthSessionService.instance.userId;
    final cleanOwner = ownerId.isNotEmpty ? ownerId : 'unknown';
    final ms = DateTime.now().millisecondsSinceEpoch;
    final targetStoragePath = '$cleanOwner/$paymentId/${ms}_$cleanName';
    final cleanNote = (customNote == null || customNote.trim().isEmpty)
        ? 'Receipt uploaded by parent. Awaiting superadmin verification.'
        : customNote.trim();
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();

    final idx = _payments.indexWhere((p) => p.id == paymentId);
    final existing = idx != -1 ? _payments[idx] : null;

    Future<void> applyLocally({
      required String resolvedReceiptUrl,
      required bool queueOffline,
      String? stagedPath,
    }) async {
      if (idx != -1 && existing != null) {
        _payments[idx] = existing.copyWith(
          status: 'submitted',
          receiptUrl: resolvedReceiptUrl,
          rejectionReason: null,
          submittedAt: now,
          notes: cleanNote,
        );
        _emit();
        await _saveToCache();
      }

      if (queueOffline) {
        await OfflineSyncService.instance.enqueue(
          entityType: OfflineEntityTypes.paymentReceipt,
          operation: 'update',
          id: paymentId,
          payload: {
            'id': paymentId,
            'status': 'submitted',
            'submitted_at': nowIso,
            'notes': cleanNote,
            'rejection_reason': null,
          },
          localMediaPath: stagedPath,
          storageBucket: receiptsBucket,
          storagePath: targetStoragePath,
          mediaPayloadField: 'receipt_url',
          displayLabel: 'Receipt: ${existing?.month ?? "Tuition"}',
          triggerImmediateSync: false,
        );
      }
    }

    Future<bool> stageAndQueue() async {
      final stagedPath = await OfflineSyncService.instance.stageMediaBytes(
        bytes: receiptBytes,
        fileName: cleanName,
      );
      await applyLocally(
        resolvedReceiptUrl: 'local://$stagedPath',
        queueOffline: true,
        stagedPath: stagedPath,
      );
      return false;
    }

    final client = SupabaseService.instance.client;
    if (!ConnectivityService.instance.isOnline || client == null) {
      return await stageAndQueue();
    }

    try {
      final uploadedUrl = await StorageService.uploadFile(
        bucket: receiptsBucket,
        path: targetStoragePath,
        bytes: receiptBytes,
        upsert: true,
        throwOnError: true,
      );
      if (uploadedUrl == null || uploadedUrl.isEmpty) {
        throw Exception('Receipt upload failed.');
      }

      await submitPaymentReceipt(
        paymentId: paymentId,
        receiptUrl: uploadedUrl,
        customNote: cleanNote,
      );
      return true;
    } catch (e) {
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
        return await stageAndQueue();
      }
      rethrow;
    }
  }

  /// Parent submits an uploaded receipt URL for verification (routes push strictly to superadmins).
  Future<void> submitPaymentReceipt({
    required String paymentId,
    required String receiptUrl,
    String? customNote,
  }) async {
    final client = SupabaseService.instance.client;
    if (client == null) throw Exception('Not connected to the server.');
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    final existing = idx != -1 ? _payments[idx] : null;
    final submittedAt = DateTime.now();
    final cleanNote = (customNote == null || customNote.isEmpty)
        ? 'Receipt uploaded by parent. Awaiting superadmin verification.'
        : customNote;

    _markLocalMutation();
    await client.from('monthly_payments').update({
      'status': 'submitted',
      'receipt_url': receiptUrl,
      'submitted_at': submittedAt.toUtc().toIso8601String(),
      'notes': cleanNote,
      'rejection_reason': null,
    }).eq('id', paymentId);

    if (idx != -1 && existing != null) {
      _payments[idx] = existing.copyWith(
        status: 'submitted',
        receiptUrl: receiptUrl,
        submittedAt: submittedAt,
        notes: cleanNote,
        rejectionReason: null,
      );
      _emit();
      await _saveToCache();
    } else {
      await refresh();
    }

    unawaited(() async {
      try {
        final superRows = await client
            .from('profiles')
            .select('id')
            .eq('role', 'superadmin')
            .or('is_suspended.is.null,is_suspended.eq.false');
        if (superRows is List && superRows.isNotEmpty) {
          final superIds = superRows
              .map((r) => r['id']?.toString() ?? '')
              .where((id) => id.isNotEmpty)
              .toList();
          if (superIds.isNotEmpty) {
            await PushNotificationService.instance.dispatchPushToUsers(
              userIds: superIds,
              title: 'Payment Receipt Submitted',
              body: existing != null
                  ? '${existing.parentName} uploaded a tuition receipt for ${existing.month}.'
                  : 'A parent uploaded a tuition receipt for verification.',
              type: 'payment_approval',
              data: {
                'payment_id': paymentId,
                'template_key': 'payment_receipt_submitted',
                'params': {
                  'parent_name': existing?.parentName ?? '',
                  'month': existing?.month ?? '',
                },
              },
            );
          }
        }
      } catch (e) {
        debugPrint('[PaymentService] Superadmin receipt notification note: $e');
      }
    }());
  }

  Future<void> _updatePaymentReviewRow(
    SupabaseClient client,
    String paymentId,
    Map<String, dynamic> fields,
  ) async {
    try {
      await client.from('monthly_payments').update(fields).eq('id', paymentId);
    } on PostgrestException catch (e) {
      if (e.code == '42703' && fields.containsKey('verified_by_name')) {
        final fallback = Map<String, dynamic>.from(fields)
          ..remove('verified_by_name');
        await client
            .from('monthly_payments')
            .update(fallback)
            .eq('id', paymentId);
      } else {
        rethrow;
      }
    }
  }

  String _resolveReviewerDisplayName(String? adminName) {
    final explicit = adminName?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;
    return AuthSessionService.instance.userName.trim();
  }

  /// Superadmin approves the payment (strictly online-only).
  Future<void> approvePayment({
    required String paymentId,
    String? adminName,
  }) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) throw Exception('Not connected to the server.');
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    final existing = idx != -1 ? _payments[idx] : null;
    final reviewerId = AuthSessionService.instance.userId;
    final reviewerName = _resolveReviewerDisplayName(adminName);
    if (reviewerId.isNotEmpty && reviewerName.isNotEmpty) {
      _reviewerNamesById[reviewerId] = reviewerName;
    }
    final reviewedAt = DateTime.now();
    _markLocalMutation();
    await _updatePaymentReviewRow(client, paymentId, {
      'status': 'approved',
      'reviewed_at': reviewedAt.toUtc().toIso8601String(),
      'reviewed_by': reviewerId.isEmpty ? null : reviewerId,
      if (reviewerName.isNotEmpty) 'verified_by_name': reviewerName,
      'rejection_reason': null,
    });

    if (idx != -1 && existing != null) {
      _payments[idx] = existing.copyWith(
        status: 'approved',
        reviewedAt: reviewedAt,
        reviewedBy: reviewerId.isEmpty ? null : reviewerId,
        verifiedByName: reviewerName.isNotEmpty ? reviewerName : null,
        rejectionReason: null,
      );
      _emit();
      await _saveToCache();
    } else {
      await refresh();
    }

    if (existing != null && existing.registrationFee > 0) {
      unawaited(() async {
        try {
          await client
              .from('students')
              .update({'registration_fee_paid': true})
              .eq('id', existing.studentId);
          await StudentService.instance.fetchStudentsFromCloud();
        } catch (e) {
          debugPrint('[PaymentService] registration_fee_paid sync note: $e');
        }
      }());
    }

    if (existing != null && existing.parentId.isNotEmpty) {
      PushNotificationService.instance.dispatchPushToUsers(
        userIds: [existing.parentId],
        title: 'Payment Approved',
        body:
            'Your tuition payment for ${existing.month} (${existing.studentName}) has been approved.',
        type: 'payment_approval',
        data: {
          'payment_id': paymentId,
          'template_key': 'payment_approved',
          'params': {
            'student_name': existing.studentName,
            'month': existing.month,
          },
        },
      );
    }
  }

  /// Superadmin rejects the payment with a mandatory reason (strictly online-only).
  Future<void> rejectPayment({
    required String paymentId,
    required String reason,
    String? adminName,
  }) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) throw Exception('Not connected to the server.');
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    final existing = idx != -1 ? _payments[idx] : null;
    final reviewerId = AuthSessionService.instance.userId;
    final reviewerName = _resolveReviewerDisplayName(adminName);
    if (reviewerId.isNotEmpty && reviewerName.isNotEmpty) {
      _reviewerNamesById[reviewerId] = reviewerName;
    }
    final reviewedAt = DateTime.now();
    _markLocalMutation();
    await _updatePaymentReviewRow(client, paymentId, {
      'status': 'rejected',
      'rejection_reason': reason,
      'reviewed_at': reviewedAt.toUtc().toIso8601String(),
      'reviewed_by': reviewerId.isEmpty ? null : reviewerId,
      if (reviewerName.isNotEmpty) 'verified_by_name': reviewerName,
    });

    if (idx != -1 && existing != null) {
      _payments[idx] = existing.copyWith(
        status: 'rejected',
        rejectionReason: reason,
        reviewedAt: reviewedAt,
        reviewedBy: reviewerId.isEmpty ? null : reviewerId,
        verifiedByName: reviewerName.isNotEmpty ? reviewerName : null,
      );
      _emit();
      await _saveToCache();
    } else {
      await refresh();
    }

    if (existing != null && existing.parentId.isNotEmpty) {
      PushNotificationService.instance.dispatchPushToUsers(
        userIds: [existing.parentId],
        title: 'Payment Rejected',
        body:
            'Your tuition receipt for ${existing.month} was rejected: $reason',
        type: 'payment_overdue',
        data: {
          'payment_id': paymentId,
          'template_key': 'payment_rejected',
          'params': {
            'month': existing.month,
            'reason': reason,
          },
        },
      );
    }
  }

  /// Superadmin sends a tuition reminder announcement to parents (online-only).
  Future<void> sendMonthlyTuitionReminder(String month) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client == null) {
      throw Exception('Unable to connect to server.');
    }
    final params = <String, dynamic>{'month': month};
    final rendered = NotificationTemplates.render(
      templateKey: 'monthly_tuition_reminder',
      params: params,
      languageCode: LocaleNotifier.instance.currentLanguageCode,
    );
    await client.from('announcements').insert({
      'title': rendered.title,
      'content': rendered.body,
      'target_audience': 'parents',
      'author_name': AuthSessionService.instance.userName,
      'is_pinned': false,
    });
    await PushNotificationService.instance.dispatchPushNotificationToAll(
      title: rendered.title,
      body: rendered.body,
      targetAudience: 'parents',
      type: 'payment_reminder',
      showLocally: false,
      data: {
        'template_key': 'monthly_tuition_reminder',
        'params': params,
      },
    );
  }

  /// Superadmin marks an overdue payment and records an in-app alert (online-only).
  Future<void> sendOverdueAlertToAdmin(MonthlyPayment payment) async {
    _requireSuperAdmin();
    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      throw const OfflineActionException();
    }
    final client = SupabaseService.instance.client;
    if (client != null && payment.isPending) {
      _markLocalMutation();
      await client
          .from('monthly_payments')
          .update({'status': 'overdue'})
          .eq('id', payment.id);
      final idx = _payments.indexWhere((p) => p.id == payment.id);
      if (idx != -1) {
        _payments[idx] = _payments[idx].copyWith(status: 'overdue');
        _emit();
        await _saveToCache();
      }
    }
    final params = <String, dynamic>{
      'student_name': payment.studentName,
      'parent_name': payment.parentName,
      'month': payment.month,
    };
    final rendered = NotificationTemplates.render(
      templateKey: 'overdue_tuition_admin_alert',
      params: params,
      languageCode: LocaleNotifier.instance.currentLanguageCode,
    );
    NotificationCenterService.instance.addNotification(
      title: rendered.title,
      body: rendered.body,
      type: 'payment_overdue',
      data: {
        'payment_id': payment.id,
        'parent_id': payment.parentId,
        'template_key': 'overdue_tuition_admin_alert',
        'params': params,
      },
    );
  }

  /// Invoke the idempotent PostgreSQL monthly reminder dispatcher (Superadmin only).
  Future<int> checkAndSendMonthlyFeeReminders() async {
    if (!AuthSessionService.instance.isSuperAdmin) return 0;
    if (!ConnectivityService.instance.isOnline) return 0;
    final client = SupabaseService.instance.client;
    if (client == null) return 0;

    try {
      final res = await client.rpc('dispatch_due_monthly_fee_reminders');
      return JsonParsers.asInt(res, 0);
    } catch (e) {
      debugPrint(
          '[PaymentService] Idempotent monthly fee reminder RPC note: $e');
      return 0;
    }
  }
}
