import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/models/halaqah.dart';
import '../../../core/services/auth_session_service.dart';
import '../../../core/services/halaqah_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/curved_green_header_layout.dart';
import '../../../widgets/pro_ui_kit.dart';
import '../../admin/halaqah_management_sheet.dart';
import '../../admin/invite_codes_bottom_sheet.dart';
import '../../admin/user_management_screen.dart';
import '../../announcements/announcements_sheet.dart';
import '../../announcements/post_announcement_dialog.dart';
import '../../attendance/admin_teacher_attendance_screen.dart';
import '../../payments/payments_screen.dart';
import '../../settings/settings_sheet.dart';
import 'homework_tab.dart';

/// Flagship "More" Hub:
/// - Profile summary hero card
/// - Grouped service menus separated cleanly by role (Admin, Teacher, Parent)
class MoreTab extends StatelessWidget {
  final Widget? headerActions;

  const MoreTab({super.key, this.headerActions});

  void _showTeacherHalaqahDialog(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final assignedHalaqah = AuthSessionService.instance.assignedHalaqahName;
    final classStudents = StudentService.instance.getStudentsForHalaqah(
      assignedHalaqah,
      halaqahId: AuthSessionService.instance.assignedHalaqahId,
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.border),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: p.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.school_rounded,
                            color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        loc.assignedCircle,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded,
                        size: 19, color: p.inkSecondary),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                assignedHalaqah,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                loc.tr('ustazStudentsMeta', {
                  'name': AuthSessionService.instance.userName,
                  'countLabel': classStudents.length == 1
                      ? loc.translate('studentCountOne')
                      : loc.tr('studentCountMany',
                          {'count': '${classStudents.length}'}),
                }),
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                loc.translate('dailyCurriculumDesc'),
                style: TextStyle(
                  fontSize: 12,
                  color: p.inkSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.translate('classRosterHeader'),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: p.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (classStudents.isEmpty)
                      Text(
                        loc.translate('noStudentsCurrentlyAssigned'),
                        style: TextStyle(fontSize: 12, color: p.inkSecondary),
                      )
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(ctx).size.height * 0.35,
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: classStudents
                                .map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 5),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            '• ${s.fullName}',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: p.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          loc.tr('juzShort',
                                              {'juz': '${s.currentJuz}'}),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: p.inkSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(loc.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AuthSessionService.instance.roleNotifier,
      builder: (context, currentRole, _) {
        final isSuperAdmin = currentRole == 'superadmin';
        final isAdmin = currentRole == 'admin' || isSuperAdmin;
        final isTeacher = currentRole == 'teacher';
        final isParent = currentRole == 'parent';

        final userName = AuthSessionService.instance.userName;
        final userEmail = AuthSessionService.instance.userEmail;
        final avatarUrl = AuthSessionService.instance.avatarUrl;
        final roleLabel = isSuperAdmin
            ? loc.roleSuperadmin
            : (isAdmin
                ? loc.roleAdmin
                : (isTeacher ? loc.roleTeacher : loc.roleParent));

        return CurvedGreenHeaderLayout(
          mode: CurvedHeaderMode.profile,
          headerContent: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loc.navMore,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (headerActions != null) headerActions!,
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => SettingsSheet.show(context),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      ProAvatar(
                        name: userName,
                        imageUrl: avatarUrl,
                        radius: 26,
                        color: AppColors.goldWarm,
                        showGoldRing: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (userEmail.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                userEmail,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFFAD882)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                roleLabel,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFAD882),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        size: 22,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bodyChildren: [

            if (isAdmin) ...[
              _buildGroupLabel(p, loc.centerManagement.toUpperCase()),
              const SizedBox(height: 8),
              ProCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _buildMenuTile(
                      p: p,
                      icon: Icons.manage_accounts_rounded,
                      iconColor: p.primary,
                      title: loc.userManagement,
                      subtitle: loc.translate('manageUsersSubtitle'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UserManagementScreen(),
                          ),
                        );
                      },
                    ),
                    _buildDivider(p),
                    _buildMenuTile(
                      p: p,
                      icon: Icons.menu_book_rounded,
                      iconColor: p.primary,
                      title: loc.studyCircles,
                      subtitle: loc.translate('manageCirclesSubtitle'),
                      onTap: () => HalaqahManagementSheet.show(context),
                    ),
                    _buildDivider(p),
                    _buildMenuTile(
                      p: p,
                      icon: Icons.fact_check_rounded,
                      iconColor: p.primary,
                      title: loc.translate('teacherAttendanceTitle'),
                      subtitle: loc.translate('teacherAttendanceSubtitle'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AdminTeacherAttendanceScreen(),
                          ),
                        );
                      },
                    ),
                    _buildDivider(p),
                    _buildMenuTile(
                      p: p,
                      icon: Icons.vpn_key_rounded,
                      iconColor: p.gold,
                      title: loc.inviteCodes,
                      subtitle: loc.translate('generateInvitesSubtitle'),
                      onTap: () => InviteCodesBottomSheet.show(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],

            if (isTeacher) ...[
              _buildGroupLabel(p, loc.assignedCircle.toUpperCase()),
              const SizedBox(height: 8),
              ProCard(
                padding: EdgeInsets.zero,
                child: _buildMenuTile(
                  p: p,
                  icon: Icons.school_rounded,
                  iconColor: p.primary,
                  title: loc.studyCircles,
                  subtitle: () {
                    final classes = HalaqahService.instance
                        .getHalaqahsForTeacher(AuthSessionService.instance.userId);
                    final label = classes.isNotEmpty
                        ? classes.map((Halaqah h) => h.name).join(' • ')
                        : AuthSessionService.instance.assignedHalaqahName;
                    return loc.tr('rosterAndCurriculumMeta', {
                      'circle': label,
                    });
                  }(),
                  onTap: () => _showTeacherHalaqahDialog(context),
                ),
              ),
              const SizedBox(height: 22),
            ],

            _buildGroupLabel(p, loc.academyOverview),
            const SizedBox(height: 8),
            ProCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildMenuTile(
                    p: p,
                    icon: Icons.campaign_rounded,
                    iconColor: p.gold,
                    title: loc.schoolAnnouncements,
                    subtitle: isAdmin
                        ? loc.translate('broadcastNoticesSubtitle')
                        : loc.officialCirculars,
                    onTap: () => AnnouncementsSheet.show(context, initialTab: 1),
                    trailing: isAdmin
                        ? InkWell(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (_) => const PostAnnouncementDialog(),
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: p.gold.withOpacity(0.35)),
                              ),
                              child: Text(
                                loc.post,
                                style: TextStyle(
                                  color: p.gold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                        : null,
                  ),
                  if (isParent) ...[
                    _buildDivider(p),
                    _buildMenuTile(
                      p: p,
                      icon: Icons.payments_rounded,
                      iconColor: p.primary,
                      title: loc.tuitionAndFees,
                      subtitle: loc.translate('parentFeesSubtitle'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PaymentsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                  if (isSuperAdmin) ...[
                    _buildDivider(p),
                    _buildMenuTile(
                      p: p,
                      icon: Icons.assignment_turned_in_rounded,
                      iconColor: p.primary,
                      title: loc.navHomework,
                      subtitle: loc.translate('homeworkOversightSubtitle'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const Scaffold(
                              body: HomeworkTab(showBackButton: true),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 22),

            _buildGroupLabel(p, loc.accountAndSecurity),
            const SizedBox(height: 8),
            ProCard(
              padding: EdgeInsets.zero,
              child: _buildMenuTile(
                p: p,
                icon: Icons.settings_rounded,
                iconColor: p.primary,
                title: loc.portalSettings,
                subtitle: loc.portalSettingsSubtitle,
                onTap: () => SettingsSheet.show(context),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGroupLabel(AppPalette p, String text) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: p.isDark ? const Color(0xFFA5BCB3) : const Color(0xFF4F5D57),
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildDivider(AppPalette p) {
    return Divider(height: 1, indent: 68, color: p.border.withOpacity(0.75));
  }

  Widget _buildMenuTile({
    required AppPalette p,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.inkSecondary,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                Builder(
                  builder: (ctx) => Icon(
                    Directionality.of(ctx) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: p.inkMuted,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
