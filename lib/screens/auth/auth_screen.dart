import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/localization/locale_notifier.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/auth_session_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/curved_green_header_layout.dart';
import '../../widgets/islamic_pattern_painter.dart';
import '../../widgets/pro_ui_kit.dart';

/// Flagship Login & Invite-Code Sign-Up Screen for Kheyrukum Islamic Center.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUpMode = false;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  final _inviteCodeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _isInviteVerified = false;
  String? _verifiedRole;

  bool _isAwaitingEmailOtp = false;
  String _pendingVerificationEmail = '';
  String? _pendingInviteCode;
  String? _pendingFullName;
  bool _isResendingCode = false;
  int _resendCooldownSeconds = 0;
  int _authCooldownSeconds = 0;
  Timer? _cooldownTimer;

  bool _isLoading = false;
  String? _errorMessage;

  static const String phoneSecondary = '+251913494428';
  static const String telegramLink = 'https://t.me/+251943422222';
  static const String whatsappLink = 'https://wa.me/251943422222';

  @override
  void initState() {
    super.initState();
    if (!AuthSessionService.instance.isAuthenticated) {
      unawaited(SupabaseService.instance.prepareForFreshAuth());
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _inviteCodeCtrl.dispose();
    _nameCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startCooldownTicker() {
    if (_cooldownTimer?.isActive == true) return;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 0 && _authCooldownSeconds <= 0) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_resendCooldownSeconds > 0) _resendCooldownSeconds--;
        if (_authCooldownSeconds > 0) _authCooldownSeconds--;
      });
      if (_resendCooldownSeconds <= 0 && _authCooldownSeconds <= 0) {
        timer.cancel();
      }
    });
  }

  void _enterEmailOtpStep({
    required String email,
    String? inviteCode,
    String? fullName,
    int initialResendCooldown = 0,
    String? infoMessage,
  }) {
    setState(() {
      _isAwaitingEmailOtp = true;
      _isSignUpMode = false;
      _isInviteVerified = false;
      _pendingVerificationEmail = email.trim();
      _pendingInviteCode = inviteCode;
      _pendingFullName = fullName;
      _otpCtrl.clear();
      _errorMessage = null;
      if (initialResendCooldown > 0) {
        _resendCooldownSeconds = initialResendCooldown;
      }
    });
    if (initialResendCooldown > 0) {
      _startCooldownTicker();
    }
    if (infoMessage != null && infoMessage.isNotEmpty) {
      _showSuccessSnackBar(infoMessage);
    }
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.pinePrimary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> _handleSignIn() async {
    if (_isLoading || _authCooldownSeconds > 0) return;
    final loc = AppLocalizations.of(context);
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      _showToast(loc.translate('enterCredsMsg'));
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await SupabaseService.instance.signIn(
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      final active = await AuthSessionService.instance.syncFromSupabaseProfile();
      if (!mounted) return;
      if (!active || !SupabaseService.instance.isAuthenticated) {
        _showToast(loc.translate('suspendedInactiveMsg'));
        return;
      }
      Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
    } else if (res['requiresEmailVerification'] == true) {
      final targetEmail =
          (res['email']?.toString() ?? email).trim().toLowerCase();
      _enterEmailOtpStep(
        email: targetEmail,
        initialResendCooldown: 0,
        infoMessage: loc.translate('emailNotVerifiedOtpMsg'),
      );
      unawaited(_handleResendEmailOtp(autoTriggered: true));
    } else if (res['isRateLimited'] == true) {
      final isEmailLimit = res['rateLimitType'] == 'email';
      final waitSeconds = (res['retryAfterSeconds'] as int?) ?? 30;
      setState(() {
        _authCooldownSeconds = waitSeconds;
      });
      _startCooldownTicker();
      _showToast(
        loc.translate(
          isEmailLimit ? 'tooManyEmailRequestsMsg' : 'tooManyLoginAttemptsMsg',
        ),
      );
    } else {
      final msg = res['message']?.toString() ?? loc.translate('signInFailedMsg');
      _showToast(msg);
    }
  }

  Future<void> _handleVerifyInvite() async {
    final loc = AppLocalizations.of(context);
    final code = _inviteCodeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      _showToast(loc.translate('enterInviteCodeMsg'));
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await SupabaseService.instance.checkInviteCode(code);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['valid'] == true) {
      setState(() {
        _isInviteVerified = true;
        _verifiedRole = res['role'];
        if (res['target_email'] != null && _emailCtrl.text.isEmpty) {
          _emailCtrl.text = res['target_email'];
        }
      });
    } else {
      _showToast(res['message'] ?? loc.translate('invalidInviteCodeMsg'));
    }
  }

  Future<void> _handleCreateAccount() async {
    if (_isLoading || _authCooldownSeconds > 0) return;
    final loc = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showToast(loc.translate('completeAllFieldsMsg'));
      return;
    }

    if (!SupabaseService.isValidEmail(email)) {
      _showToast(loc.translate('invalidEmailFormatMsg'));
      return;
    }

    if (password.length < 6) {
      _showToast(loc.translate('passwordMin6Msg'));
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await SupabaseService.instance.registerWithInviteCode(
      code: _inviteCodeCtrl.text.trim(),
      fullName: name,
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      if (res['requiresEmailVerification'] == true) {
        _enterEmailOtpStep(
          email: res['email']?.toString() ?? email,
          inviteCode: res['inviteCode']?.toString() ?? _inviteCodeCtrl.text.trim(),
          fullName: res['fullName']?.toString() ?? name,
          initialResendCooldown: (res['cooldownSeconds'] as int?) ?? 60,
          infoMessage: loc.translate('accountCreatedVerifyEmailMsg'),
        );
        return;
      }

      await AuthSessionService.instance.syncFromSupabaseProfile();
      if (mounted) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
      }
    } else if (res['isRateLimited'] == true) {
      final isEmailLimit = res['rateLimitType'] == 'email';
      final waitSeconds = (res['retryAfterSeconds'] as int?) ?? 30;
      setState(() {
        _authCooldownSeconds = waitSeconds;
        if (isEmailLimit) _resendCooldownSeconds = waitSeconds;
      });
      _startCooldownTicker();
      _showToast(
        loc.translate(
          isEmailLimit ? 'tooManyEmailRequestsMsg' : 'tooManyLoginAttemptsMsg',
        ),
      );
    } else if (res['alreadyRegistered'] == true) {
      setState(() {
        _isSignUpMode = false;
        _isInviteVerified = false;
      });
      _showToast(
        res['message']?.toString() ?? loc.translate('registrationFailedMsg'),
      );
    } else {
      _showToast(
        res['isEmailDeliveryError'] == true
            ? loc.translate('emailDeliveryFailedMsg')
            : (res['message']?.toString() ??
                loc.translate('registrationFailedMsg')),
      );
    }
  }

  Future<void> _handleVerifyEmailOtp() async {
    if (_isLoading || _authCooldownSeconds > 0) return;
    final loc = AppLocalizations.of(context);
    final code = _otpCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (code.length < 6 || code.length > 8) {
      _showToast(loc.translate('enterValidOtpCodeMsg'));
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await SupabaseService.instance.verifyEmailOtp(
      email: _pendingVerificationEmail,
      token: code,
      inviteCode: _pendingInviteCode,
      fullName: _pendingFullName,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      final active = await AuthSessionService.instance.syncFromSupabaseProfile();
      if (!mounted) return;
      if (!active || !SupabaseService.instance.isAuthenticated) {
        _showToast(loc.translate('suspendedInactiveMsg'));
        return;
      }
      Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
    } else if (res['isInvalidOtp'] == true) {
      _showToast(loc.translate('invalidOrExpiredOtpMsg'));
    } else if (res['isRateLimited'] == true) {
      final waitSeconds = (res['retryAfterSeconds'] as int?) ?? 30;
      setState(() => _authCooldownSeconds = waitSeconds);
      _startCooldownTicker();
      _showToast(loc.translate('tooManyLoginAttemptsMsg'));
    } else {
      _showToast(res['message']?.toString() ?? loc.translate('signInFailedMsg'));
    }
  }

  Future<void> _handleResendEmailOtp({bool autoTriggered = false}) async {
    if (_isResendingCode || _resendCooldownSeconds > 0) return;
    final loc = AppLocalizations.of(context);

    setState(() {
      _isResendingCode = true;
      if (!autoTriggered) {
        _errorMessage = null;
      }
    });

    final res = await SupabaseService.instance.resendVerificationEmail(
      _pendingVerificationEmail,
    );

    if (!mounted) return;
    setState(() => _isResendingCode = false);

    if (res['success'] == true) {
      setState(() {
        _resendCooldownSeconds = (res['cooldownSeconds'] as int?) ?? 60;
      });
      _startCooldownTicker();
      _showSuccessSnackBar(loc.translate('verificationCodeSentMsg'));
    } else {
      final waitSeconds = res['retryAfterSeconds'] as int?;
      if (waitSeconds != null && waitSeconds > 0) {
        setState(() => _resendCooldownSeconds = waitSeconds);
        _startCooldownTicker();
        if (autoTriggered) return;
      }
      if (res['isEmailDeliveryError'] == true) {
        _showToast(loc.translate('emailDeliveryFailedMsg'));
      } else {
        _showToast(
          res['isRateLimited'] == true
              ? loc.translate('tooManyEmailRequestsMsg')
              : (res['message']?.toString() ??
                  loc.translate('registrationFailedMsg')),
        );
      }
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.of(context).danger,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _launchExternalUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        _showContactSheet();
      }
    } catch (_) {
      if (mounted) {
        _showContactSheet();
      }
    }
  }

  void _showContactSheet() {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ProBottomSheetShell(
        title: loc.translate('kheyrukumSupportTitle'),
        subtitle: loc.translate('supportAddressSubtitle'),
        icon: Icons.support_agent_rounded,
        iconColor: p.gold,
        heightFactor: 0.48,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildContactTile(
              icon: Icons.send_rounded,
              color: const Color(0xFF0EA5E9),
              title: loc.translate('telegramOfficialLabel'),
              subtitle: '+251 943 42 22 22',
              trailingIcon: Icons.open_in_new_rounded,
              onTap: () {
                Navigator.pop(ctx);
                _launchExternalUrl(telegramLink);
              },
            ),
            const SizedBox(height: 10),
            _buildContactTile(
              icon: Icons.chat_rounded,
              color: p.success,
              title: loc.translate('whatsappOfficialLabel'),
              subtitle: '+251 943 42 22 22',
              trailingIcon: Icons.open_in_new_rounded,
              onTap: () {
                Navigator.pop(ctx);
                _launchExternalUrl(whatsappLink);
              },
            ),
            const SizedBox(height: 10),
            _buildContactTile(
              icon: Icons.phone_rounded,
              color: p.gold,
              title: loc.translate('directPhoneSupportLabel'),
              subtitle: '+251 913 49 44 28',
              trailingIcon: Icons.call_rounded,
              onTap: () {
                Navigator.pop(ctx);
                _launchExternalUrl('tel:$phoneSecondary');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required IconData trailingIcon,
    required VoidCallback onTap,
  }) {
    final p = AppColors.of(context);
    return ProCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: p.inkSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(trailingIcon, color: p.inkMuted, size: 18),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: CurvedGreenHeaderLayout.lightStatusBarStyle(context),
      child: Scaffold(
        backgroundColor: p.canvas,
        resizeToAvoidBottomInset: true,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const ClampingScrollPhysics(),
          child: Column(
            children: [
                  // Full-bleed curved Deep Pine Sanctuary Header
                  Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(
                          24,
                          topInset + 22,
                          24,
                          58,
                        ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.pineRich, AppColors.pinePrimary, AppColors.pineDeep],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(36),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Circular Logo Seal
                      Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: AppColors.goldWarm,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.24),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(
                                Icons.school_rounded,
                                color: AppColors.pinePrimary,
                                size: 42,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'ኸይሩኩም እስላማዊ ማዕከል',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        loc.appName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.primaryFontFamily,
                          color: AppColors.goldWarm,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppTheme.amiriFontFamily,
                          color: Colors.white.withOpacity(0.95),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        loc.portalTagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.78),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(36),
                      ),
                      child: IslamicGeometricPattern(
                        color: Colors.white,
                        opacity: 0.055,
                        cellSize: 52,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: MediaQuery.of(context).padding.top + 8,
                  end: 14,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.24),
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: Colors.white.withOpacity(0.18)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final entry in const [
                          ('en', 'EN'),
                          ('ar', 'عربي'),
                          ('am', 'አማ'),
                        ])
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () =>
                                LocaleNotifier.instance.setLocale(entry.$1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: LocaleNotifier
                                            .instance.currentLanguageCode ==
                                        entry.$1
                                    ? AppColors.goldWarm.withOpacity(0.25)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: LocaleNotifier
                                              .instance.currentLanguageCode ==
                                          entry.$1
                                      ? AppColors.goldWarm
                                      : Colors.white.withOpacity(0.85),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Elevated Overlapping Form Card
            Transform.translate(
              offset: const Offset(0, -30),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ProCard(
                    borderRadius: 28,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_isAwaitingEmailOtp) ...[
                          ProSegmentedControl(
                            labels: [loc.signIn, loc.joinWithCode],
                            selectedIndex: _isSignUpMode ? 1 : 0,
                            onChanged: (idx) {
                              setState(() {
                                _isSignUpMode = idx == 1;
                                _errorMessage = null;
                              });
                            },
                          ),
                          const SizedBox(height: 20),
                        ],

                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: p.danger.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: p.danger.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: p.danger,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.danger,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          child: _isAwaitingEmailOtp
                              ? _buildEmailOtpForm(p)
                              : (_isSignUpMode
                                  ? _buildSignUpForm(p)
                                  : _buildLoginForm(p)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Sleek Support Bar (SafeArea-protected from gesture nav bar)
            SafeArea(
              top: false,
              bottom: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      Text(
                        loc.translate('needAssistancePrompt'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildSocialLinksRow(p),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildLoginForm(AppPalette p) {
    final loc = AppLocalizations.of(context);
    return Column(
      key: const ValueKey('login_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          loc.welcomeBack,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: p.ink,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          loc.signInToAccount,
          style: TextStyle(fontSize: 12.5, color: p.inkSecondary),
        ),
        const SizedBox(height: 18),
        _buildInputField(
          p: p,
          controller: _emailCtrl,
          label: loc.email,
          hintText: loc.translate('parentEmailHint'),
          prefixIcon: Icons.person_outline_rounded,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        _buildInputField(
          p: p,
          controller: _passwordCtrl,
          label: loc.password,
          hintText: '••••••••',
          prefixIcon: Icons.lock_outline_rounded,
          isPassword: true,
          obscureText: _obscurePassword,
          onToggleVisibility: () =>
              setState(() => _obscurePassword = !_obscurePassword),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () {
              _showToast(loc.translate('resetPasswordAdminMsg'));
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: const Size(40, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              loc.forgotPassword,
              style: TextStyle(
                color: p.primary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildPrimaryCta(
          p: p,
          title: _authCooldownSeconds > 0
              ? loc.tr('waitSecondsCta', {'seconds': '$_authCooldownSeconds'})
              : loc.signIn,
          isLoading: _isLoading,
          isDisabled: _authCooldownSeconds > 0,
          onTap: _handleSignIn,
        ),
      ],
    );
  }

  Widget _buildEmailOtpForm(AppPalette p) {
    final loc = AppLocalizations.of(context);
    return Column(
      key: const ValueKey('otp_verify_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.primary.withValues(alpha: 0.25)),
              ),
              child: Icon(
                Icons.mark_email_read_outlined,
                color: p.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('verifyEmailOtpTitle'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    loc.tr('verifyEmailOtpSubtitle', {
                      'email': _pendingVerificationEmail,
                    }),
                    style: TextStyle(
                      fontSize: 12,
                      color: p.inkSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          loc.translate('verificationCodeLabel'),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: p.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 8,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(
            color: p.ink,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: 8,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: loc.translate('verificationCodeHint'),
            hintStyle: TextStyle(
              color: p.inkMuted.withValues(alpha: 0.45),
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: 8,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
        const SizedBox(height: 18),
        _buildPrimaryCta(
          p: p,
          title: _authCooldownSeconds > 0
              ? loc.tr('waitSecondsCta', {'seconds': '$_authCooldownSeconds'})
              : loc.translate('verifyCodeCta'),
          isLoading: _isLoading,
          isDisabled: _authCooldownSeconds > 0,
          onTap: _handleVerifyEmailOtp,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: (_isResendingCode || _resendCooldownSeconds > 0)
                  ? null
                  : () => _handleResendEmailOtp(),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: _isResendingCode
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(p.primary),
                      ),
                    )
                  : Text(
                      _resendCooldownSeconds > 0
                          ? loc.tr('resendCodeInSec', {
                              'seconds': '$_resendCooldownSeconds',
                            })
                          : loc.translate('resendCodeCta'),
                      style: TextStyle(
                        color: _resendCooldownSeconds > 0
                            ? p.inkMuted
                            : p.primary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() {
                        _isAwaitingEmailOtp = false;
                        _otpCtrl.clear();
                        _errorMessage = null;
                      });
                    },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                loc.translate('backToSignIn'),
                style: TextStyle(
                  color: p.inkSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 15,
              color: p.inkMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                loc.translate('checkSpamFolderTip'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.inkMuted,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSignUpForm(AppPalette p) {
    final loc = AppLocalizations.of(context);
    return Column(
      key: const ValueKey('signup_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_isInviteVerified) ...[
          Text(
            loc.joinWithCode,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.ink,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            loc.translate('enterRegCodePrompt'),
            style: TextStyle(fontSize: 12.5, color: p.inkSecondary),
          ),
          const SizedBox(height: 18),
          _buildInputField(
            p: p,
            controller: _inviteCodeCtrl,
            label: loc.invitationCode,
            hintText: loc.translate('inviteCodeExampleHint'),
            prefixIcon: Icons.vpn_key_outlined,
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 18),
          _buildPrimaryCta(
            p: p,
            title: loc.joinWithCode,
            isLoading: _isLoading,
            onTap: _handleVerifyInvite,
          ),
        ] else ...[
          if (_verifiedRole != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.primary.withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.primary.withOpacity(0.32)),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_rounded, color: p.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      loc.tr('verifiedAsRole', {
                        'role': loc.localizedRoleBadge(_verifiedRole!),
                      }),
                      style: TextStyle(
                        color: p.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isInviteVerified = false;
                        _verifiedRole = null;
                      });
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      loc.edit,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          _buildInputField(
            p: p,
            controller: _nameCtrl,
            label: loc.fullName,
            hintText: loc.fullName,
            prefixIcon: Icons.badge_outlined,
          ),
          const SizedBox(height: 12),
          _buildInputField(
            p: p,
            controller: _emailCtrl,
            label: loc.emailAddress,
            hintText: loc.translate('exampleEmailHint'),
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _buildInputField(
            p: p,
            controller: _passwordCtrl,
            label: loc.password,
            hintText: loc.translate('min6CharsHint'),
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            obscureText: _obscurePassword,
            onToggleVisibility: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
          const SizedBox(height: 18),
          _buildPrimaryCta(
            p: p,
            title: loc.createAccount,
            isLoading: _isLoading,
            onTap: _handleCreateAccount,
          ),
        ],
      ],
    );
  }

  Widget _buildInputField({
    required AppPalette p,
    required TextEditingController controller,
    required String label,
    required String hintText,
    required IconData prefixIcon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: p.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: isPassword && obscureText,
          textCapitalization: textCapitalization,
          keyboardType: keyboardType,
          style: TextStyle(
            color: p.ink,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(prefixIcon, color: p.inkSecondary, size: 19),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      obscureText
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: p.inkMuted,
                      size: 19,
                    ),
                    onPressed: onToggleVisibility,
                  )
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryCta({
    required AppPalette p,
    required String title,
    required bool isLoading,
    bool isDisabled = false,
    required VoidCallback onTap,
  }) {
    final blocked = isLoading || isDisabled;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: isDisabled
              ? [
                  AppColors.pineRich.withValues(alpha: 0.55),
                  AppColors.pinePrimary.withValues(alpha: 0.55),
                ]
              : const [AppColors.pineRich, AppColors.pinePrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: isDisabled
            ? const []
            : [
                BoxShadow(
                  color: AppColors.pinePrimary.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: blocked ? null : onTap,
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.goldWarm),
                    ),
                  )
                : Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSocialLinksRow(AppPalette p) {
    final loc = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        _buildSocialChip(
          p: p,
          icon: Icons.send_rounded,
          label: loc.translate('telegramShort'),
          color: const Color(0xFF0EA5E9),
          onTap: () => _launchExternalUrl(telegramLink),
        ),
        _buildSocialChip(
          p: p,
          icon: Icons.chat_rounded,
          label: loc.translate('whatsappShort'),
          color: p.success,
          onTap: () => _launchExternalUrl(whatsappLink),
        ),
        _buildSocialChip(
          p: p,
          icon: Icons.support_agent_rounded,
          label: loc.translate('contactShort'),
          color: p.gold,
          onTap: _showContactSheet,
        ),
      ],
    );
  }

  Widget _buildSocialChip({
    required AppPalette p,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: p.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
