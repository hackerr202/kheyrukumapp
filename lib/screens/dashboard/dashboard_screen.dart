import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/announcement.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/chat_message.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/absence_service.dart';
import '../../core/services/announcement_service.dart';
import '../../core/services/auth_session_service.dart';
import '../../core/services/connectivity_service.dart';
import '../../core/services/halaqah_service.dart';
import '../../core/services/homework_service.dart';
import '../../core/services/messaging_service.dart';
import '../../core/services/notification_center_service.dart';
import '../../core/services/offline_sync_service.dart';
import '../../core/services/payment_service.dart';
import '../../core/services/prayer_reminder_service.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/services/student_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/teacher_attendance_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/announcement_banner.dart';
import '../../widgets/curved_green_header_layout.dart';
import '../../widgets/kheyrukum_nav_bar.dart';
import '../../widgets/offline_status_banner.dart';
import '../announcements/announcements_sheet.dart';
import '../attendance/admin_teacher_attendance_screen.dart';
import '../attendance/teacher_attendance_tab.dart';
import '../messages/chat_screen.dart';
import '../payments/payments_screen.dart';
import '../settings/settings_sheet.dart';
import 'tabs/home_tab.dart';
import 'tabs/homework_tab.dart';
import 'tabs/messages_tab.dart';
import 'tabs/more_tab.dart';
import 'tabs/students_tab.dart';

/// Main Flagship Dashboard Shell for Kheyrukum Islamic Center.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentTabIndex = 0;
  int _unreadAnnouncementsCount = 0;
  int _unreadNotificationsCount = NotificationCenterService.instance.unreadCount;
  late final ValueNotifier<int> _unreadTotalNotifier =
      ValueNotifier<int>(_unreadNotificationsCount);
  final ValueNotifier<int> _unreadMessagesNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> _messagesNewChatTrigger = ValueNotifier<int>(0);
  final ValueNotifier<Announcement?> _activeAlertNotifier =
      ValueNotifier<Announcement?>(null);
  Timer? _alertDismissTimer;
  StreamSubscription<Announcement>? _alertSub;
  StreamSubscription<List<Announcement>>? _announcementsSub;
  StreamSubscription<List<AppNotification>>? _notifsSub;
  StreamSubscription<Map<String, String>>? _prayerSub;
  StreamSubscription<List<Conversation>>? _conversationsSub;
  StreamSubscription<Map<String, dynamic>>? _notifTapSub;
  StreamSubscription<void>? _reconnectedSub;

  void _updateUnreadTotal() {
    _unreadTotalNotifier.value =
        _unreadAnnouncementsCount + _unreadNotificationsCount;
  }

  @override
  void initState() {
    super.initState();

    _initOfflineAndCloudServices();
    _recomputeUnreadMessages();
    PushNotificationService.instance.requestNotificationPermissions();

    _notifTapSub = PushNotificationService.instance.onNotificationTap
        .listen(_handleNotificationTap);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending =
          PushNotificationService.instance.consumePendingNavigationIntent();
      if (pending != null && mounted) {
        _handleNotificationTap(pending);
      }
    });

    // 1. Listen for immediate popup alerts when a new announcement arrives
    _alertSub = AnnouncementService.instance.onNewAnnouncementAlert
        .listen((announcement) {
      if (!mounted) return;
      _triggerAlertToast(announcement);
    });

    // 2. Stream unread announcements count from Supabase Realtime
    _announcementsSub =
        AnnouncementService.instance.streamAnnouncements().listen((list) {
      if (!mounted) return;
      AnnouncementService.instance.registerKnownIds(list.map((a) => a.id));
      final unread =
          list.where((a) => !AnnouncementService.instance.isRead(a.id)).length;
      _unreadAnnouncementsCount = unread;
      _updateUnreadTotal();
    });

    // 3. Stream unread system notifications
    _notifsSub = NotificationCenterService.instance.stream.listen((list) {
      if (!mounted) return;
      _unreadNotificationsCount =
          NotificationCenterService.instance.unreadCount;
      _updateUnreadTotal();
    });

    // 4. Stream unread chat messages for the Messages tab badge
    _conversationsSub =
        MessagingService.instance.conversationsStream.listen((_) {
      if (!mounted) return;
      _recomputeUnreadMessages();
    });

    // 5. Start daily prayer reminder
    PrayerReminderService.instance.start();
    _prayerSub = PrayerReminderService.instance.onPrayerAlert.listen((alert) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      _triggerAlertToast(Announcement(
        id: 'prayer-${DateTime.now().millisecondsSinceEpoch}',
        title: alert['title'] ?? loc.timeForPrayerDefault,
        content: alert['body'] ?? loc.prayerReminderBodyDefault,
        targetAudience: 'all',
        authorName: loc.adhanPrayerReminderTitle,
        isPinned: true,
        createdAt: DateTime.now(),
      ));
    });
  }

  void _recomputeUnreadMessages() {
    final convos = MessagingService.instance.getConversationsForUser(
      AuthSessionService.instance.userId,
      role: AuthSessionService.instance.currentRole,
    );
    final total = convos.fold<int>(0, (sum, c) => sum + c.unreadCount);
    if (mounted) {
      _unreadMessagesNotifier.value = total;
    }
  }

  Future<void> _initOfflineAndCloudServices() async {
    final uid = AuthSessionService.instance.userId.isNotEmpty
        ? AuthSessionService.instance.userId
        : (SupabaseService.instance.currentUser?.id ?? '');

    await NotificationCenterService.instance.loadForCurrentUser();

    if (uid.isNotEmpty) {
      OfflineSyncService.instance.onBatchSynced = (syncedTypes) {
        if (!mounted) return;
        unawaited(() async {
          if (syncedTypes.contains(OfflineEntityTypes.student) ||
              syncedTypes.contains(OfflineEntityTypes.attendance) ||
              syncedTypes.contains(OfflineEntityTypes.weeklyReport)) {
            await StudentService.instance.refreshAll();
          }
          if (syncedTypes.contains(OfflineEntityTypes.homeworkAssignment) ||
              syncedTypes.contains(OfflineEntityTypes.homeworkSubmission)) {
            await HomeworkService.instance.refreshAll();
          }
          if (syncedTypes.contains(OfflineEntityTypes.absenceRequest)) {
            await AbsenceService.instance.refreshAll();
          }
          if (syncedTypes.contains(OfflineEntityTypes.chatMessage)) {
            await MessagingService.instance.refreshAndSubscribe();
          }
          if (syncedTypes.contains(OfflineEntityTypes.paymentReceipt)) {
            await PaymentService.instance.refresh();
          }
          if (syncedTypes.contains(OfflineEntityTypes.announcement)) {
            await AnnouncementService.instance.fetchFromCloud();
          }
          _recomputeUnreadMessages();
        }());
      };

      await OfflineSyncService.instance.initializeForUser(uid);
    }

    _reconnectedSub?.cancel();
    _reconnectedSub = ConnectivityService.instance.onReconnected.listen((_) {
      unawaited(() async {
        final active =
            await AuthSessionService.instance.syncFromSupabaseProfile();
        if (!active && mounted && SupabaseService.instance.currentUser == null) {
          Navigator.of(context, rootNavigator: true)
              .pushNamedAndRemoveUntil(AppRoutes.auth, (_) => false);
          return;
        }
        await OfflineSyncService.instance.syncPendingMutations();
        await _bootstrapCloudServices();
      }());
    });

    await _bootstrapCloudServices();
  }

  Future<void> _bootstrapCloudServices() async {
    if (!ConnectivityService.instance.isOnline) {
      // Offline cold-start: hydrate every module cache immediately with zero wait.
      await Future.wait([
        HalaqahService.instance.fetchHalaqahs(),
        StudentService.instance.refreshAll(),
        AnnouncementService.instance.refreshAndSubscribe(),
        HomeworkService.instance.refreshAll(),
        AbsenceService.instance.refreshAll(),
        MessagingService.instance.refreshAndSubscribe(),
        PaymentService.instance.refreshAndSubscribe(),
        TeacherAttendanceService.instance.refreshAndSubscribe(),
      ]);
      _recomputeUnreadMessages();
      return;
    }

    await SupabaseService.ensureInitialized().timeout(
      const Duration(seconds: 4),
      onTimeout: () => false,
    );
    if (!mounted) return;

    final active = await AuthSessionService.instance.syncFromSupabaseProfile();
    if (!active && mounted && SupabaseService.instance.currentUser == null) {
      Navigator.of(context, rootNavigator: true)
          .pushNamedAndRemoveUntil(AppRoutes.auth, (_) => false);
      return;
    }

    // Phase A: Critical primary workspace data (circles, students, announcements)
    await Future.wait([
      HalaqahService.instance.fetchHalaqahs(),
      StudentService.instance.refreshAll(),
      AnnouncementService.instance.refreshAndSubscribe(),
    ]);
    if (!mounted) return;
    // Stagger secondary cloud syncs so mobile 4G sockets & UI frames avoid startup saturation
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    await Future.wait([
      HomeworkService.instance.refreshAll(),
      AbsenceService.instance.refreshAll(),
      MessagingService.instance.refreshAndSubscribe(),
      PaymentService.instance.refreshAndSubscribe(),
      TeacherAttendanceService.instance.refreshAndSubscribe(),
      PushNotificationService.instance.registerDeviceToken(),
    ]);
    _recomputeUnreadMessages();
  }

  void _triggerAlertToast(Announcement announcement) {
    _alertDismissTimer?.cancel();
    _activeAlertNotifier.value = announcement;

    _alertDismissTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) _activeAlertNotifier.value = null;
    });
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    if (!mounted) return;
    final nav = AppRoutes.navigatorKey.currentState;
    nav?.popUntil((route) =>
        route.settings.name == AppRoutes.dashboard || route.isFirst);

    final type = (data['type'] ?? '').toString().toLowerCase().trim();
    final conversationId = (data['conversation_id'] ?? '').toString().trim();
    final isSuperAdmin = AuthSessionService.instance.isSuperAdmin;
    final isTeacher = AuthSessionService.instance.isTeacher;
    final isParent = AuthSessionService.instance.isParent;

    int targetTab = _currentTabIndex;
    bool openAnnouncements = false;

    if (type == 'message' || type == 'chat' || conversationId.isNotEmpty) {
      targetTab = 2;
      if (targetTab != _currentTabIndex && mounted) {
        setState(() => _currentTabIndex = targetTab);
      }
      if (conversationId.isNotEmpty) {
        Conversation? match;
        for (final c in MessagingService.instance.allConversations) {
          if (c.id == conversationId) {
            match = c;
            break;
          }
        }
        if (match != null) {
          final targetConvo = match;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            AppRoutes.navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  conversationId: targetConvo.id,
                  conversationTitle: targetConvo.title,
                ),
              ),
            );
          });
        }
      }
      return;
    } else if (type.startsWith('payment') ||
        type.contains('tuition') ||
        type.contains('fee')) {
      if (isSuperAdmin) {
        targetTab = 3;
      } else if (isParent) {
        targetTab = 4;
      } else if (AuthSessionService.instance.canAccessPayments) {
        nav?.push(
          MaterialPageRoute(
            builder: (_) => const PaymentsScreen(),
          ),
        );
        return;
      } else {
        targetTab = 0;
      }
    } else if (type.startsWith('teacher_attendance')) {
      if (isTeacher) {
        targetTab = 4;
      } else if (AuthSessionService.instance.isAdmin) {
        nav?.push(
          MaterialPageRoute(
            builder: (_) => const AdminTeacherAttendanceScreen(),
          ),
        );
        return;
      }
    } else if (type == 'attendance' ||
        type.startsWith('absence') ||
        type == 'excuse' ||
        type == 'hifz' ||
        type == 'weekly_report') {
      targetTab = 1;
    } else if (type.startsWith('homework') || type == 'assignment') {
      if (isSuperAdmin) {
        nav?.push(
          MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: HomeworkTab(showBackButton: true),
            ),
          ),
        );
        return;
      }
      targetTab = 3;
    } else if (type == 'announcement' || type == 'broadcast') {
      targetTab = 0;
      openAnnouncements = true;
    } else if (type == 'prayer') {
      targetTab = 0;
    }

    if (targetTab != _currentTabIndex && mounted) {
      setState(() => _currentTabIndex = targetTab);
    }

    if (openAnnouncements) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AnnouncementsSheet.show(context, initialTab: 1);
        }
      });
    }
  }

  @override
  void dispose() {
    PrayerReminderService.instance.stop();
    _alertDismissTimer?.cancel();
    _alertSub?.cancel();
    _announcementsSub?.cancel();
    _notifsSub?.cancel();
    _prayerSub?.cancel();
    _conversationsSub?.cancel();
    _notifTapSub?.cancel();
    _reconnectedSub?.cancel();
    _unreadTotalNotifier.dispose();
    _unreadMessagesNotifier.dispose();
    _messagesNewChatTrigger.dispose();
    _activeAlertNotifier.dispose();
    super.dispose();
  }

  void _openNotificationsSheet() {
    AnnouncementService.instance.markAllAsRead();
    _unreadAnnouncementsCount = 0;
    _updateUnreadTotal();
    AnnouncementsSheet.show(context, initialTab: 0);
  }

  late final Widget _headerActions = Builder(
    builder: (ctx) {
      final loc = AppLocalizations.of(ctx);
      return DashboardHeaderActions(
        unreadCountNotifier: _unreadTotalNotifier,
        notificationsTooltip: loc.schoolAnnouncements,
        settingsTooltip: loc.portalSettings,
        onOpenNotifications: _openNotificationsSheet,
        onOpenSettings: () => SettingsSheet.show(ctx),
      );
    },
  );

  late final Widget _homeTab = HomeTab(
    onNavigateToTab: (index) {
      setState(() {
        _currentTabIndex = index;
      });
    },
    headerActions: _headerActions,
  );
  late final Widget _studentsTab = StudentsTab(headerActions: _headerActions);
  late final Widget _messagesTab = MessagesTab(
    newChatTrigger: _messagesNewChatTrigger,
    headerActions: _headerActions,
  );
  late final Widget _homeworkTab = HomeworkTab(headerActions: _headerActions);
  late final Widget _paymentsTab = PaymentsScreen(
    embedded: true,
    headerActions: _headerActions,
  );
  late final Widget _teacherAttendanceTab = TeacherAttendanceTab(
    headerActions: _headerActions,
  );
  late final Widget _moreTab = MoreTab(headerActions: _headerActions);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, _, __) {
        final p = AppColors.of(context);
        final loc = AppLocalizations.of(context);

        return ValueListenableBuilder<String>(
          valueListenable: AuthSessionService.instance.roleNotifier,
          builder: (context, currentRole, _) {
            final isSuperAdmin = currentRole == 'superadmin';
            final isTeacher = currentRole == 'teacher';
            final isParent = currentRole == 'parent';

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: CurvedGreenHeaderLayout.lightStatusBarStyle(context),
              child: Scaffold(
                backgroundColor: p.canvas,
                body: Stack(
                  children: [
                    // Edge-to-edge tabs with non-overlapping high-contrast offline banner above header
                    Positioned.fill(
                      child: Column(
                        children: [
                          const OfflineStatusBanner(
                            fullWidthBar: true,
                            includeSafeAreaTop: true,
                          ),
                          Expanded(
                            child: ValueListenableBuilder<bool>(
                              valueListenable:
                                  ConnectivityService.instance.isOnlineNotifier,
                              builder: (context, isOnline, _) {
                                return ValueListenableBuilder<OfflineSyncStatus>(
                                  valueListenable: OfflineSyncService
                                      .instance.statusNotifier,
                                  builder: (context, syncStatus, _) {
                                    final bannerVisible =
                                        OfflineStatusBanner.shouldShow(
                                      isOnline,
                                      syncStatus,
                                    );
                                    return MediaQuery.removePadding(
                                      context: context,
                                      removeTop: bannerVisible,
                                      child: IndexedStack(
                                        index: _currentTabIndex,
                                        children: [
                                          _homeTab,
                                          _studentsTab,
                                          _messagesTab,
                                          isSuperAdmin
                                              ? _paymentsTab
                                              : _homeworkTab,
                                          isParent
                                              ? _paymentsTab
                                              : (isTeacher
                                                  ? _teacherAttendanceTab
                                                  : _moreTab),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

              // Real-time Incoming Announcement Banner
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ValueListenableBuilder<Announcement?>(
                  valueListenable: _activeAlertNotifier,
                  builder: (context, activeAlert, _) {
                    if (activeAlert == null) return const SizedBox.shrink();
                    return AnnouncementBanner(
                      announcement: activeAlert,
                      onTap: () {
                        _activeAlertNotifier.value = null;
                        AnnouncementsSheet.show(context, initialTab: 1);
                      },
                      onDismiss: () {
                        _activeAlertNotifier.value = null;
                      },
                    );
                  },
                ),
              ),

              // Bottom Fade Scrim + Floating Frosted-Glass Pill Dock
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.35, 0.72, 1.0],
                              colors: [
                                p.canvas.withValues(alpha: 0.0),
                                p.canvas.withValues(alpha: 0.86),
                                p.canvas,
                                p.canvas,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                        child: ValueListenableBuilder<int>(
                          valueListenable: _unreadMessagesNotifier,
                          builder: (context, unreadMessages, _) {
                            final navItems = [
                              KheyrukumNavItem(
                                icon: Icons.home_outlined,
                                activeIcon: Icons.home_rounded,
                                label: loc.navHome,
                              ),
                              KheyrukumNavItem(
                                icon: Icons.people_outline_rounded,
                                activeIcon: Icons.people_rounded,
                                label: loc.navCircles,
                              ),
                              KheyrukumNavItem(
                                icon: Icons.chat_bubble_outline_rounded,
                                activeIcon: Icons.chat_bubble_rounded,
                                label: loc.navMessages,
                                badgeCount: unreadMessages,
                              ),
                              isSuperAdmin
                                  ? KheyrukumNavItem(
                                      icon: Icons.payments_outlined,
                                      activeIcon: Icons.payments_rounded,
                                      label: loc.navPayments,
                                    )
                                  : KheyrukumNavItem(
                                      icon: Icons.assignment_turned_in_outlined,
                                      activeIcon:
                                          Icons.assignment_turned_in_rounded,
                                      label: loc.navHomework,
                                    ),
                              isParent
                                  ? KheyrukumNavItem(
                                      icon: Icons.payments_outlined,
                                      activeIcon: Icons.payments_rounded,
                                      label: loc.navPayments,
                                    )
                                  : (isTeacher
                                      ? KheyrukumNavItem(
                                          icon: Icons.fact_check_outlined,
                                          activeIcon: Icons.fact_check_rounded,
                                          label: loc.navAttendance,
                                        )
                                      : KheyrukumNavItem(
                                          icon: Icons.grid_view_outlined,
                                          activeIcon: Icons.grid_view_rounded,
                                          label: loc.navMore,
                                        )),
                            ];
                            return KheyrukumNavBar(
                              selectedIndex: _currentTabIndex,
                              items: navItems,
                              onTabChanged: (index) {
                                setState(() {
                                  _currentTabIndex = index;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
            );
          },
        );
      },
    );
  }
}
