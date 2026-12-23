import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/invitation_code.dart';
import 'connectivity_service.dart';

/// Service class to manage Supabase Cloud initialization, authentication,
/// email verification, and the Admin Invitation Code registration workflow for Kheyrukum.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  // Project credentials: Support --dart-define with safe fallbacks
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://tjhqpzvjzmpyrridtpsj.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_zTV0p7ofXzpZ_sWbUwcCgg_2NpvA_3g',
  );

  static bool _isInitialized = false;
  static String? _initializationError;
  static Future<void>? _initFuture;
  static const int _otpResendCooldownSeconds = 60;
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Validates basic email format before sending auth/OTP requests.
  static bool isValidEmail(String raw) => _emailRegex.hasMatch(raw.trim());

  bool _authRequestInFlight = false;
  bool _resendInFlight = false;
  final Map<String, DateTime> _lastOtpSentByEmail = {};

  /// Check if Supabase is initialized, and attempt on-demand retry if needed
  static Future<bool> ensureInitialized() async {
    if (_isInitialized && Supabase.instance.client != null) return true;
    await initialize();
    return _isInitialized;
  }

  /// Initialize Supabase (memoized so concurrent startup calls share one future).
  static Future<void> initialize() {
    if (_isInitialized) return Future.value();
    return _initFuture ??= _doInitialize();
  }

  static Future<void> _doInitialize() async {
    if (supabaseUrl == 'YOUR_SUPABASE_URL') {
      debugPrint('[SupabaseService] Credentials not yet configured.');
      _initFuture = null;
      return;
    }

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      _isInitialized = true;
      _initializationError = null;
      debugPrint('[SupabaseService] Initialized successfully.');
    } catch (e) {
      _initializationError = e.toString();
      debugPrint('[SupabaseService] Initialization error: $e');
      try {
        if (Supabase.instance.client != null) {
          _isInitialized = true;
          _initializationError = null;
          return;
        }
      } catch (_) {}
      _initFuture = null;
    }
  }

  SupabaseClient? get client => _isInitialized ? Supabase.instance.client : null;

  User? get currentUser => client?.auth.currentUser;

  bool get isAuthenticated => currentUser != null;

  /// Fetch user profile from public.profiles
  Future<Map<String, dynamic>?> getUserProfile() async {
    if (!_isInitialized || currentUser == null) return null;
    try {
      final res = await client!
          .from('profiles')
          .select('id, role, full_name, email, phone, avatar_url, is_suspended, halaqah_id, halaqah_name')
          .eq('id', currentUser!.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));
      return res;
    } catch (e) {
      debugPrint('[SupabaseService] Failed to load profile: $e');
      if (ConnectivityService.isNetworkError(e)) {
        ConnectivityService.instance.reportNetworkFailure();
      }
      return null;
    }
  }

  /// 1. Validate Admin-Generated Invitation Code before signup (safe RPC — no table dump)
  Future<Map<String, dynamic>> checkInviteCode(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) {
      return {'valid': false, 'message': 'Please enter an invitation code.'};
    }

    if (!await ensureInitialized()) {
      return {'valid': false, 'message': 'Unable to connect to Supabase: ${_initializationError ?? "offline"}'};
    }

    try {
      final response = await client!.rpc(
        'validate_invitation_code',
        params: {'p_code': clean},
      );

      if (response is Map && response['valid'] == true) {
        final role = response['target_role']?.toString() ?? '';
        return {
          'valid': true,
          'role': role,
          'message': 'Code verified for $role role.',
        };
      }

      return {
        'valid': false,
        'message': 'Invite code is invalid, expired, or already used.',
      };
    } catch (e) {
      return {'valid': false, 'message': 'Invalid code or server error: ${cleanErrorMessage(e)}'};
    }
  }

  /// Converts any raw backend/auth/database exception into a human-friendly message
  static String cleanErrorMessage(dynamic e) {
    if (e == null) return 'An unexpected error occurred. Please try again.';

    // 1. Direct typed inspection if PostgrestException
    if (e is PostgrestException) {
      final code = e.code?.trim().toUpperCase();
      final msg = e.message.trim();
      final lowerMsg = msg.toLowerCase();

      if (code == '42501' ||
          lowerMsg.contains('row-level security') ||
          lowerMsg.contains('violates row-level') ||
          lowerMsg.contains('permission denied')) {
        return 'Access denied: You do not have permission to perform this action.';
      }
      if (code == '23505' || lowerMsg.contains('unique constraint') || lowerMsg.contains('already exists')) {
        return 'A record with this information already exists.';
      }
      if (code == '23503' || lowerMsg.contains('foreign key')) {
        return 'The referenced item (class, parent, or teacher) was not found.';
      }
      if (code == '23502' || lowerMsg.contains('not-null constraint') || lowerMsg.contains('null value in column')) {
        return 'Please fill in all required fields.';
      }
      if (code == 'PGRST204' || lowerMsg.contains('schema cache')) {
        return 'Database schema is currently updating. Please try again in a few moments.';
      }
      if (code == 'PGRST116') {
        return 'The requested record could not be found.';
      }
      if (code == '22P02') {
        return 'Invalid format or identifier provided.';
      }
      if (code == '42P01') {
        return 'Service is temporarily unavailable. Please try again later.';
      }

      // Check if message contains Postgres internals
      if (lowerMsg.contains('violates') ||
          lowerMsg.contains('relation ') ||
          lowerMsg.contains('column ') ||
          lowerMsg.contains('syntax error')) {
        return 'Database operation failed. Please check your details and try again.';
      }

      if (msg.isNotEmpty) {
        return msg;
      }
    }

    final str = e.toString();
    final lower = str.toLowerCase();

    // 2. PostgreSQL & PostgREST codes and phrases in String form
    if (lower.contains('42501') ||
        lower.contains('violates row-level security policy') ||
        lower.contains('row-level security') ||
        lower.contains('permission denied')) {
      return 'Access denied: You do not have permission to perform this action.';
    }
    if (lower.contains('23505') || lower.contains('unique constraint') || lower.contains('already exists')) {
      return 'A record with this information already exists.';
    }
    if (lower.contains('23503') || lower.contains('foreign key constraint')) {
      return 'The referenced item (class, parent, or teacher) was not found.';
    }
    if (lower.contains('23502') || lower.contains('not-null constraint') || lower.contains('null value in column')) {
      return 'Please fill in all required fields.';
    }
    if (lower.contains('pgrst204') || lower.contains('schema cache')) {
      return 'Database schema is currently updating. Please try again in a few moments.';
    }
    if (lower.contains('pgrst116')) {
      return 'The requested record could not be found.';
    }
    if (lower.contains('22p02')) {
      return 'Invalid format or identifier provided.';
    }
    if (lower.contains('42p01')) {
      return 'Service is temporarily unavailable. Please try again later.';
    }

    // 3. Auth error patterns
    if (e is AuthApiException) {
      final code = (e.code ?? '').trim().toLowerCase();
      final msg = e.message.trim();
      final lowerMsg = msg.toLowerCase();
      final status = (e.statusCode ?? '').trim();

      if (code == 'invalid_credentials' ||
          lowerMsg.contains('invalid login credentials') ||
          lowerMsg.contains('invalid credentials')) {
        return 'Incorrect email or password. Please check your details and try again.';
      }
      if (code == 'email_not_confirmed' || lowerMsg.contains('email not confirmed')) {
        return 'Your email is not verified yet. Enter the verification code sent to your email or tap Resend Code.';
      }
      if (code == 'over_email_send_rate_limit' ||
          lowerMsg.contains('email rate limit') ||
          lowerMsg.contains('only request this after')) {
        return 'A verification code was recently sent. Please wait before requesting another code.';
      }
      if (status == '429' ||
          code == 'over_request_rate_limit' ||
          lowerMsg.contains('rate limit') ||
          lowerMsg.contains('too many requests')) {
        return 'Too many sign-in attempts from this network. Please wait a moment and try again.';
      }
      if (code == 'otp_expired' ||
          lowerMsg.contains('token has expired') ||
          (lowerMsg.contains('otp') &&
              (lowerMsg.contains('invalid') || lowerMsg.contains('expired')))) {
        return 'This verification code is invalid or has expired. Tap Resend Code to get a new one.';
      }
      if (lowerMsg.contains('error sending confirmation') ||
          lowerMsg.contains('error sending email') ||
          lowerMsg.contains('smtp') ||
          (status == '500' && lowerMsg.contains('mail'))) {
        return 'Could not deliver the verification email right now. Please tap Resend Code in a moment.';
      }
      if (code == 'user_already_exists' ||
          code == 'email_exists' ||
          lowerMsg.contains('user already registered') ||
          lowerMsg.contains('already in use')) {
        return 'An account with this email already exists. Please log in instead.';
      }
      if (msg.isNotEmpty) {
        return msg;
      }
    }

    if (lower.contains('invalid login credentials') || lower.contains('invalid credentials')) {
      return 'Incorrect email or password. Please check your details and try again.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Your email is not verified yet. Enter the verification code sent to your email or tap Resend Code.';
    }
    if (lower.contains('token has expired') ||
        (lower.contains('otp') && (lower.contains('invalid') || lower.contains('expired')))) {
      return 'This verification code is invalid or has expired. Tap Resend Code to get a new one.';
    }
    if (lower.contains('user already registered') || lower.contains('already in use')) {
      return 'An account with this email already exists. Please log in instead.';
    }
    if (lower.contains('password should be at least') || lower.contains('password')) {
      if (lower.contains('least 6') || lower.contains('short')) {
        return 'Password must be at least 6 characters long.';
      }
    }
    if (lower.contains('email rate limit') || lower.contains('only request this after')) {
      return 'A verification code was recently sent. Please wait before requesting another code.';
    }
    if (lower.contains('rate limit') || lower.contains('too many requests')) {
      return 'Too many sign-in attempts from this network. Please wait a moment and try again.';
    }
    if (lower.contains('jwt expired') || lower.contains('token expired') || lower.contains('session expired')) {
      return 'Your session has expired. Please sign in again.';
    }

    // 4. Network / Socket errors
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('clientexception') ||
        lower.contains('network') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timeoutexception') ||
        lower.contains('timed out')) {
      return 'Unable to reach the server. Please verify your internet connection.';
    }

    // 5. Storage errors
    if (lower.contains('bucket not found')) {
      return 'Storage service bucket was not found. Please contact administration.';
    }
    if (lower.contains('payload too large') || lower.contains('entity too large')) {
      return 'The selected file exceeds the maximum allowed upload size.';
    }
    if (lower.contains('storage') && (lower.contains('not found') || lower.contains('404'))) {
      return 'Requested file was not found on cloud storage.';
    }

    // 6. Platform / Permission errors
    if (lower.contains('permission_denied') || lower.contains('permission denied')) {
      return 'Device permission was denied. Please grant permission in settings.';
    }

    // 7. Strip exception type names and PostgrestException wrappers
    final cleaned = str
        .replaceAll(RegExp(r'^(AuthApiException|AuthException|PostgrestException|StorageException|Exception|PlatformException):\s*'), '')
        .replaceAll(RegExp(r'^PostgrestException\s*\(\s*message:\s*([^,]+).*?\)$', dotAll: true), r'$1')
        .trim();

    final lowerCleaned = cleaned.toLowerCase();
    if (lowerCleaned.contains('violates') ||
        lowerCleaned.contains('relation ') ||
        lowerCleaned.contains('syntax error') ||
        lowerCleaned.contains('fkey') ||
        lowerCleaned.contains('pkey')) {
      return 'An unexpected database error occurred. Please try again.';
    }

    return cleaned.isNotEmpty ? cleaned : 'An unexpected error occurred. Please try again.';
  }

  /// Extracts retry cooldown seconds from GoTrue rate-limit messages (clamped 5..120s).
  static int? parseRetryAfterSeconds(dynamic e) {
    final text = e is AuthException ? e.message : (e?.toString() ?? '');
    final afterMatch =
        RegExp(r'after\s+(\d+)\s+second', caseSensitive: false).firstMatch(text);
    final genericMatch = afterMatch ??
        RegExp(r'(\d+)\s*s(?:ec|econd)', caseSensitive: false).firstMatch(text);
    if (genericMatch != null) {
      final parsed = int.tryParse(genericMatch.group(1) ?? '');
      if (parsed != null && parsed > 0) {
        return parsed.clamp(5, 120);
      }
    }
    return null;
  }

  /// Returns true for transient SMTP/gateway/network failures where a single retry may succeed.
  static bool _isTransientEmailError(dynamic e) {
    final code = e is AuthApiException ? (e.code ?? '').trim().toLowerCase() : '';
    final statusCode =
        e is AuthApiException ? (e.statusCode ?? '').trim() : '';
    final lowerMsg =
        (e is AuthException ? e.message : e.toString()).trim().toLowerCase();

    if (statusCode == '429' ||
        code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        code == 'invalid_credentials' ||
        code == 'user_already_exists' ||
        code == 'email_exists' ||
        lowerMsg.contains('rate limit') ||
        lowerMsg.contains('only request this after') ||
        lowerMsg.contains('user already registered')) {
      return false;
    }

    if (statusCode == '500' ||
        statusCode == '502' ||
        statusCode == '503' ||
        statusCode == '504' ||
        code == 'unexpected_failure') {
      return true;
    }

    return lowerMsg.contains('error sending confirmation') ||
        lowerMsg.contains('error sending') ||
        lowerMsg.contains('smtp') ||
        lowerMsg.contains('timeout') ||
        lowerMsg.contains('timed out') ||
        lowerMsg.contains('socketexception') ||
        lowerMsg.contains('connection reset') ||
        lowerMsg.contains('connection closed') ||
        lowerMsg.contains('eof') ||
        lowerMsg.contains('temporarily unavailable');
  }

  /// Parses typed auth exceptions into structured UI flags + clean user messages.
  static Map<String, dynamic> describeAuthError(dynamic e) {
    final code = e is AuthApiException ? (e.code ?? '').trim().toLowerCase() : '';
    final statusCode =
        e is AuthApiException ? (e.statusCode ?? '').trim() : '';
    final rawMessage = e is AuthException ? e.message.trim() : e.toString();
    final lowerMsg = rawMessage.toLowerCase();

    debugPrint(
      '[SupabaseService] Auth error: type=${e.runtimeType}, code=$code, statusCode=$statusCode, message=$rawMessage',
    );

    if (code == 'email_not_confirmed' ||
        lowerMsg.contains('email not confirmed')) {
      return {
        'requiresEmailVerification': true,
        'message':
            'Your email is not verified yet. Enter the verification code sent to your email or tap Resend Code.',
      };
    }

    if (code == 'over_email_send_rate_limit' ||
        lowerMsg.contains('email rate limit') ||
        lowerMsg.contains('only request this after')) {
      return {
        'isRateLimited': true,
        'rateLimitType': 'email',
        'retryAfterSeconds': parseRetryAfterSeconds(e) ?? _otpResendCooldownSeconds,
        'message':
            'A verification code was recently sent. Please wait before requesting another code.',
      };
    }

    if (statusCode == '429' ||
        code == 'over_request_rate_limit' ||
        lowerMsg.contains('rate limit') ||
        lowerMsg.contains('too many requests')) {
      return {
        'isRateLimited': true,
        'rateLimitType': 'auth',
        'retryAfterSeconds': parseRetryAfterSeconds(e) ?? 30,
        'message':
            'Too many sign-in attempts from this network. Please wait a moment and try again.',
      };
    }

    if (code == 'otp_expired' ||
        lowerMsg.contains('token has expired') ||
        (lowerMsg.contains('otp') &&
            (lowerMsg.contains('invalid') || lowerMsg.contains('expired')))) {
      return {
        'isInvalidOtp': true,
        'message':
            'This verification code is invalid or has expired. Tap Resend Code to get a new one.',
      };
    }

    if (lowerMsg.contains('error sending confirmation') ||
        lowerMsg.contains('error sending email') ||
        lowerMsg.contains('smtp') ||
        (statusCode == '500' && lowerMsg.contains('mail'))) {
      return {
        'isEmailDeliveryError': true,
        'message':
            'Could not deliver the verification email right now. Please tap Resend Code in a moment.',
      };
    }

    return {'message': cleanErrorMessage(e)};
  }

  /// Stops background token auto-refresh and clears any stale local session
  /// without issuing network requests, preventing `/auth/v1/token` rate-limit loops.
  Future<void> prepareForFreshAuth() async {
    if (!_isInitialized || client == null) return;
    try {
      client!.auth.stopAutoRefresh();
    } catch (_) {}

    if (client!.auth.currentSession != null || currentUser != null) {
      try {
        await client!.auth.signOut(scope: SignOutScope.local);
      } catch (e) {
        debugPrint('[SupabaseService] Local session reset note: $e');
      }
    }
  }

  /// Redeems any pending invitation code for an authenticated user whose profile
  /// has not been created yet.
  Future<Map<String, dynamic>> _redeemPendingInviteIfNeeded({
    required User user,
    String? fallbackInviteCode,
    String? fallbackFullName,
    String? fallbackEmail,
    String? fallbackPhone,
  }) async {
    final existingProfile = await getUserProfile();
    if (existingProfile != null) {
      return {'success': true, 'role': existingProfile['role']};
    }

    final pendingInvite = (fallbackInviteCode?.trim().isNotEmpty == true
            ? fallbackInviteCode!.trim()
            : (user.userMetadata?['invite_code']?.toString().trim() ?? ''))
        .toUpperCase();

    if (pendingInvite.isEmpty) {
      return {'success': true};
    }

    final resolvedName = (fallbackFullName?.trim().isNotEmpty == true
            ? fallbackFullName!.trim()
            : (user.userMetadata?['full_name']?.toString().trim() ?? 'User'));
    final resolvedEmail =
        user.email?.trim().isNotEmpty == true ? user.email!.trim() : (fallbackEmail?.trim() ?? '');
    final resolvedPhone = (fallbackPhone?.trim().isNotEmpty == true
        ? fallbackPhone!.trim()
        : user.userMetadata?['phone']?.toString().trim());

    final res = await client!.rpc('consume_invitation_code', params: {
      'p_code': pendingInvite,
      'p_user_id': user.id,
      'p_full_name': resolvedName,
      'p_email': resolvedEmail,
      'p_phone': resolvedPhone,
    });

    if (res is Map && res['success'] == false) {
      try {
        await client?.auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
      return {
        'success': false,
        'message': res['message']?.toString() ?? 'Invitation code could not be redeemed.',
      };
    }

    return {
      'success': true,
      if (res is Map && res['role'] != null) 'role': res['role'],
    };
  }

  /// 2. Register new Parent or Teacher using an Invitation Code + Email + Password
  /// Pre-validates invite code BEFORE creating auth.users account and binds via authenticated RPC.
  Future<Map<String, dynamic>> registerWithInviteCode({
    required String code,
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    if (_authRequestInFlight) {
      return {
        'success': false,
        'message': 'Please wait for the current request to finish.',
      };
    }

    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      return {
        'success': false,
        'message': 'Internet connection required for registration.',
      };
    }

    if (!await ensureInitialized()) {
      return {'success': false, 'message': 'Unable to connect to Supabase: ${_initializationError ?? "offline"}'};
    }

    _authRequestInFlight = true;
    try {
      final cleanCode = code.trim().toUpperCase();
      final cleanEmail = email.trim().toLowerCase();
      final cleanName = fullName.trim();
      if (!isValidEmail(cleanEmail)) {
        return {
          'success': false,
          'isInvalidEmail': true,
          'message': 'Please enter a valid email address.',
        };
      }
      final check = await checkInviteCode(cleanCode);
      if (check['valid'] != true) {
        return {
          'success': false,
          'message': check['message'] ?? 'Invite code is invalid, expired, or already used.',
        };
      }

      await prepareForFreshAuth();

      // Step A: Create user in Supabase Auth (with 1-time retry on transient SMTP/network failure)
      final signUpData = <String, dynamic>{
        'full_name': cleanName,
        'invite_code': cleanCode,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      };
      AuthResponse authResponse;
      try {
        authResponse = await client!.auth
            .signUp(
              email: cleanEmail,
              password: password,
              data: signUpData,
            )
            .timeout(const Duration(seconds: 20));
      } catch (firstErr) {
        if (!_isTransientEmailError(firstErr)) rethrow;
        debugPrint(
          '[SupabaseService] Transient signUp/email error, retrying once: $firstErr',
        );
        await Future.delayed(const Duration(milliseconds: 1500));
        try {
          authResponse = await client!.auth
              .signUp(
                email: cleanEmail,
                password: password,
                data: signUpData,
              )
              .timeout(const Duration(seconds: 20));
        } catch (retryErr) {
          final retryCode = retryErr is AuthApiException
              ? (retryErr.code ?? '').trim().toLowerCase()
              : '';
          final retryMsg = retryErr is AuthException
              ? retryErr.message.toLowerCase()
              : retryErr.toString().toLowerCase();
          final alreadyCreated = retryCode == 'user_already_exists' ||
              retryCode == 'email_exists' ||
              retryMsg.contains('user already registered');
          if (alreadyCreated) {
            // First attempt created the unconfirmed user before SMTP timed out; send OTP now.
            await client!.auth
                .resend(
                  type: OtpType.signup,
                  email: cleanEmail,
                )
                .timeout(const Duration(seconds: 20));
            _lastOtpSentByEmail[cleanEmail] = DateTime.now();
            return {
              'success': true,
              'requiresEmailVerification': true,
              'role': check['role'],
              'email': cleanEmail,
              'inviteCode': cleanCode,
              'fullName': cleanName,
              'cooldownSeconds': _otpResendCooldownSeconds,
              'message':
                  'Account created! Enter the verification code sent to your email.',
            };
          }
          rethrow;
        }
      }

      final user = authResponse.user;
      if (user == null) {
        return {'success': false, 'message': 'Failed to create auth account.'};
      }

      // Supabase anti-enumeration returns a synthetic user with empty identities
      // and sends NO email when the email is already registered & confirmed.
      final identities = user.identities;
      if (identities != null && identities.isEmpty) {
        return {
          'success': false,
          'alreadyRegistered': true,
          'message':
              'An account with this email already exists. Please sign in instead.',
        };
      }

      // If Supabase requires email OTP confirmation before issuing a JWT session,
      // stay on AuthScreen for in-app code verification and consume invite right after.
      if (authResponse.session == null || user.emailConfirmedAt == null) {
        _lastOtpSentByEmail[cleanEmail] = DateTime.now();
        return {
          'success': true,
          'requiresEmailVerification': true,
          'role': check['role'],
          'email': cleanEmail,
          'inviteCode': cleanCode,
          'fullName': cleanName,
          'cooldownSeconds': _otpResendCooldownSeconds,
          'message': 'Account created! Enter the verification code sent to your email.',
        };
      }

      try {
        client!.auth.startAutoRefresh();
      } catch (_) {}

      // Step B: Atomically consume invitation code using authenticated session
      final redeemRes = await _redeemPendingInviteIfNeeded(
        user: user,
        fallbackInviteCode: cleanCode,
        fallbackFullName: cleanName,
        fallbackEmail: cleanEmail,
        fallbackPhone: phone,
      );
      if (redeemRes['success'] == false) {
        return redeemRes;
      }

      return {
        'success': true,
        'requiresEmailVerification': false,
        'role': redeemRes['role'] ?? check['role'],
        'email': cleanEmail,
        'message': 'Registration complete. You can now log in.',
      };
    } catch (e) {
      return {'success': false, ...describeAuthError(e)};
    } finally {
      _authRequestInFlight = false;
    }
  }

  /// Verify a numeric signup OTP code inside the app and finalize invite redemption.
  Future<Map<String, dynamic>> verifyEmailOtp({
    required String email,
    required String token,
    String? inviteCode,
    String? fullName,
    String? phone,
  }) async {
    if (_authRequestInFlight) {
      return {
        'success': false,
        'message': 'Please wait for the current request to finish.',
      };
    }

    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      return {
        'success': false,
        'message': 'Unable to reach the server. Please verify your internet connection.',
      };
    }

    if (!await ensureInitialized() || client == null) {
      return {
        'success': false,
        'message': 'Supabase service is offline: ${_initializationError ?? "Please check connection"}',
      };
    }

    final cleanEmail = email.trim().toLowerCase();
    final cleanToken = token.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanToken.length < 6 || cleanToken.length > 8) {
      return {
        'success': false,
        'isInvalidOtp': true,
        'message': 'Please enter the numeric verification code sent to your email.',
      };
    }

    _authRequestInFlight = true;
    try {
      final response = await client!.auth.verifyOTP(
        type: OtpType.signup,
        email: cleanEmail,
        token: cleanToken,
      );

      final user = response.user;
      if (user == null || response.session == null) {
        return {
          'success': false,
          'isInvalidOtp': true,
          'message': 'This verification code is invalid or has expired. Tap Resend Code to get a new one.',
        };
      }

      try {
        client!.auth.startAutoRefresh();
      } catch (_) {}

      final redeemRes = await _redeemPendingInviteIfNeeded(
        user: user,
        fallbackInviteCode: inviteCode,
        fallbackFullName: fullName,
        fallbackEmail: cleanEmail,
        fallbackPhone: phone,
      );
      if (redeemRes['success'] == false) {
        return redeemRes;
      }

      return {
        'success': true,
        'user': user,
        'role': redeemRes['role'],
      };
    } catch (e) {
      return {'success': false, ...describeAuthError(e)};
    } finally {
      _authRequestInFlight = false;
    }
  }

  /// 3. Sign In with Email & Password (with Email Verification check)
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    if (_authRequestInFlight) {
      return {
        'success': false,
        'message': 'Please wait for the current request to finish.',
      };
    }

    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      return {
        'success': false,
        'message': 'Unable to reach the server. Please verify your internet connection.',
      };
    }

    if (!await ensureInitialized() || client == null) {
      return {'success': false, 'message': 'Supabase service is offline: ${_initializationError ?? "Please check connection"}'};
    }

    final cleanEmail = email.trim().toLowerCase();
    _authRequestInFlight = true;
    try {
      final existingSession = client!.auth.currentSession;
      if (existingSession == null || existingSession.isExpired) {
        await prepareForFreshAuth();
      }

      final response = await client!.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final user = response.user;
      if (user != null) {
        final isConfirmed = user.emailConfirmedAt != null;
        if (!isConfirmed) {
          try {
            await client?.auth.signOut(scope: SignOutScope.local);
          } catch (_) {}
          return {
            'success': false,
            'requiresEmailVerification': true,
            'email': cleanEmail,
            'message': 'Your email is not verified yet. Enter the verification code sent to your email or tap Resend Code.',
          };
        }

        try {
          client!.auth.startAutoRefresh();
        } catch (_) {}

        final redeemRes = await _redeemPendingInviteIfNeeded(
          user: user,
          fallbackEmail: cleanEmail,
        );
        if (redeemRes['success'] == false) {
          return redeemRes;
        }

        return {'success': true, 'user': user};
      }
      return {'success': false, 'message': 'Invalid email or password.'};
    } catch (e) {
      final err = describeAuthError(e);
      return {
        'success': false,
        if (err['requiresEmailVerification'] == true) 'email': cleanEmail,
        ...err,
      };
    } finally {
      _authRequestInFlight = false;
    }
  }

  /// Resend verification OTP code with validation, single transient retry, and 60s cooldown guard.
  Future<Map<String, dynamic>> resendVerificationEmail(String email) async {
    if (_resendInFlight) {
      return {
        'success': false,
        'message': 'Please wait for the current request to finish.',
      };
    }

    final cleanEmail = email.trim().toLowerCase();
    if (!isValidEmail(cleanEmail)) {
      return {
        'success': false,
        'isInvalidEmail': true,
        'message': 'Please enter a valid email address.',
      };
    }

    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      return {
        'success': false,
        'message':
            'Unable to reach the server. Please verify your internet connection.',
      };
    }

    if (!await ensureInitialized() || client == null) {
      return {'success': false, 'message': 'Service unavailable.'};
    }

    final lastSent = _lastOtpSentByEmail[cleanEmail];
    if (lastSent != null) {
      final elapsed = DateTime.now().difference(lastSent).inSeconds;
      if (elapsed < _otpResendCooldownSeconds) {
        final remaining = _otpResendCooldownSeconds - elapsed;
        return {
          'success': false,
          'isRateLimited': true,
          'rateLimitType': 'email',
          'retryAfterSeconds': remaining,
          'message': 'Please wait $remaining seconds before requesting another code.',
        };
      }
    }

    _resendInFlight = true;
    try {
      try {
        await client!.auth
            .resend(
              type: OtpType.signup,
              email: cleanEmail,
            )
            .timeout(const Duration(seconds: 20));
      } catch (firstErr) {
        if (!_isTransientEmailError(firstErr)) rethrow;
        debugPrint(
          '[SupabaseService] Transient OTP resend error, retrying once: $firstErr',
        );
        await Future.delayed(const Duration(milliseconds: 1500));
        await client!.auth
            .resend(
              type: OtpType.signup,
              email: cleanEmail,
            )
            .timeout(const Duration(seconds: 20));
      }
      _lastOtpSentByEmail[cleanEmail] = DateTime.now();
      return {
        'success': true,
        'cooldownSeconds': _otpResendCooldownSeconds,
        'message': 'Verification code sent! Please check your email inbox.',
      };
    } catch (e) {
      return {'success': false, ...describeAuthError(e)};
    } finally {
      _resendInFlight = false;
    }
  }

  /// 4. Sign Out (stops auto-refresh, cancels Realtime channels, falls back to local signOut)
  Future<void> signOut() async {
    if (_isInitialized) {
      try {
        client?.auth.stopAutoRefresh();
      } catch (_) {}
      try {
        await client?.removeAllChannels();
      } catch (e) {
        debugPrint('[SupabaseService] Channel cleanup on signOut note: $e');
      }
      try {
        await client?.auth.signOut();
      } catch (e) {
        debugPrint('[SupabaseService] signOut note: $e');
        try {
          await client?.auth.signOut(scope: SignOutScope.local);
        } catch (_) {}
      }
    }
  }

  /// 5. Generate Realtime Invitation Code for Teacher or Parent (Admin)
  Future<Map<String, dynamic>> generateInviteCode({
    required String role,
    String? targetEmail,
    String? linkedStudentId,
    String? targetHalaqahId,
    int daysValid = 30,
  }) async {
    final cleanRole = role.toLowerCase().trim();
    if (cleanRole != 'teacher' && cleanRole != 'parent') {
      return {'success': false, 'message': 'Role must be teacher or parent.'};
    }

    if (!ConnectivityService.instance.isOnline &&
        !await ConnectivityService.instance.checkNow()) {
      return {
        'success': false,
        'message': 'Internet connection required to generate invitation codes.',
      };
    }

    if (!await ensureInitialized() || client == null) {
      return {'success': false, 'message': 'Supabase service is offline. Please check your internet connection.'};
    }

    try {
      // Step A: Call the atomic stored function with security definer
      final rpcRes = await client!.rpc('generate_invitation_code', params: {
        'p_role': cleanRole,
        'p_target_email': targetEmail?.trim(),
        'p_linked_student_id': linkedStudentId,
        'p_target_halaqah_id': targetHalaqahId,
        'p_days_valid': daysValid,
      });

      if (rpcRes != null && rpcRes['success'] == true) {
        return {
          'success': true,
          'code': rpcRes['code'],
          'role': rpcRes['role'],
          'data': rpcRes,
          'message': 'Invitation code created successfully: ${rpcRes['code']}',
        };
      }

      // Step B: Direct table insert fallback
      final prefix = cleanRole == 'teacher' ? 'KHY-TEA' : 'KHY-PAR';
      final randomNum = (1000 + (DateTime.now().microsecondsSinceEpoch % 9000));
      final generatedCode = '$prefix-$randomNum';

      final res = await client!.from('invitation_codes').insert({
        'code': generatedCode,
        'role': cleanRole,
        'target_email': targetEmail?.trim().isEmpty == true ? null : targetEmail?.trim(),
        'linked_student_id': linkedStudentId,
        'target_halaqah_id': targetHalaqahId,
        'expires_at': DateTime.now().toUtc().add(Duration(days: daysValid)).toIso8601String(),
        'is_used': false,
      }).select().single();

      return {
        'success': true,
        'code': res['code'],
        'role': res['role'],
        'data': res,
        'message': 'Invitation code created successfully: ${res['code']}',
      };
    } catch (e) {
      debugPrint('[SupabaseService] generateInviteCode error: $e');
      return {'success': false, 'message': cleanErrorMessage(e)};
    }
  }

  /// 6. Stream Invitation Codes in Real-Time
  Stream<List<InvitationCode>> streamInviteCodes() {
    if (client == null) {
      return Stream.value(<InvitationCode>[]);
    }

    return client!
        .from('invitation_codes')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((data) => data.map((json) => InvitationCode.fromJson(json)).toList());
  }

  /// 7. Delete an Invitation Code
  Future<bool> deleteInviteCode(String id) async {
    if (client == null) return true;
    try {
      await client!.from('invitation_codes').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] deleteInviteCode error: $e');
      return false;
    }
  }
}
