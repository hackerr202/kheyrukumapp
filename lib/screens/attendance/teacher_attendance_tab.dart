import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/halaqah.dart';
import '../../core/models/teacher_attendance.dart';
import '../../core/services/auth_session_service.dart';
import '../../core/services/halaqah_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/teacher_attendance_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/hijri_date_helper.dart';
import '../../widgets/pro_ui_kit.dart';

/// Teacher's dedicated 5th tab for daily Morning / Afternoon shift check-ins
/// and viewing approval status & attendance history.
class TeacherAttendanceTab extends StatefulWidget {
  const TeacherAttendanceTab({super.key});

  @override
  State<TeacherAttendanceTab> createState() => _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends State<TeacherAttendanceTab> {
  final Set<String> _submittingShifts = <String>{};
  bool _showExtraAfternoonShift = false;

  Future<void> _handleRefresh() async {
    await Future.wait([
      HalaqahService.instance.fetchHalaqahs(),
      TeacherAttendanceService.instance.fetchFromCloud(),
    ]);
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final h24 = local.hour;
    final m = local.minute.toString().padLeft(2, '0');
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    return '$h12:$m $suffix';
  }

  Color _statusColor(String status, AppPalette p) {
    switch (status.toLowerCase()) {
      case 'present':
        return p.success;
      case 'late':
        return p.warning;
      case 'excused':
        return p.info;
      case 'absent':
      case 'rejected':
        return p.danger;
      default:
        return p.gold;
    }
  }

  Future<void> _checkIn({
    required String shift,
    String? halaqahId,
    String? halaqahName,
  }) async {
    if (_submittingShifts.contains(shift)) return;
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    setState(() => _submittingShifts.add(shift));
    try {
      await TeacherAttendanceService.instance.logMyAttendance(
        shift: shift,
        halaqahId: halaqahId,
        halaqahName: halaqahName,
      );
      if (mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(loc.translate('teacherAttendanceLoggedMsg')),
            backgroundColor: p.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(SupabaseService.cleanErrorMessage(e)),
            backgroundColor: p.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submittingShifts.remove(shift));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final uid = AuthSessionService.instance.userId;
    final now = DateTime.now();

    return ValueListenableBuilder<List<Halaqah>>(
      valueListenable: HalaqahService.instance.halaqahsNotifier,
      builder: (context, _, __) {
        final myClasses = HalaqahService.instance.getHalaqahsForTeacher(uid);
        Halaqah? morningClass;
        Halaqah? afternoonClass;
        for (final h in myClasses) {
          if (h.isAfternoon) {
            afternoonClass ??= h;
          } else {
            morningClass ??= h;
          }
        }

        return StreamBuilder<List<TeacherAttendanceRecord>>(
          stream: TeacherAttendanceService.instance.recordsStream,
          initialData: TeacherAttendanceService.instance.allRecords,
          builder: (context, snapshot) {
            final allRecords =
                snapshot.data ?? TeacherAttendanceService.instance.allRecords;
            final myRecords =
                allRecords.where((r) => r.teacherId == uid).toList();

            final morningToday = TeacherAttendanceService.instance
                .getTodayRecordForShift(uid, 'morning', date: now);
            final afternoonToday = TeacherAttendanceService.instance
                .getTodayRecordForShift(uid, 'afternoon', date: now);

            final hasBothShifts = (morningClass != null &&
                    afternoonClass != null) ||
                morningToday != null && afternoonToday != null ||
                afternoonClass != null ||
                _showExtraAfternoonShift;

            final monthPrefix = now.toIso8601String().substring(0, 7);
            int approvedMonth = 0;
            int pendingMonth = 0;
            int lateMonth = 0;
            for (final r in myRecords) {
              if (!r.sessionDateKey.startsWith(monthPrefix)) continue;
              if (r.isPresent) approvedMonth++;
              if (r.isPending) pendingMonth++;
              if (r.isLate) lateMonth++;
            }

            return RefreshIndicator(
              color: p.primary,
              onRefresh: _handleRefresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProHeroCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            loc
                                                .translate(
                                                    'teacherAttendanceHeader')
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.0,
                                              color: AppColors.goldWarm,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            loc.formatTodayDateBanner(),
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            HijriDateHelper.format(now, loc),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: Colors.white
                                                  .withOpacity(0.78),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (myClasses.length > 1)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.14),
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                        child: Text(
                                          loc.tr('teacherClassesCountTag', {
                                            'count': '${myClasses.length}',
                                          }),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.goldWarm,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      _buildStat(
                                        loc.approved,
                                        '$approvedMonth',
                                        const Color(0xFF4ADE80),
                                      ),
                                      _buildDivider(),
                                      _buildStat(
                                        loc.translate('pendingApprovalShort'),
                                        '$pendingMonth',
                                        AppColors.goldWarm,
                                      ),
                                      _buildDivider(),
                                      _buildStat(
                                        loc.lateStatus,
                                        '$lateMonth',
                                        Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ProSectionHeader(
                            title: loc.translate('todayShiftsTitle'),
                            trailing: (afternoonClass == null &&
                                    afternoonToday == null &&
                                    !_showExtraAfternoonShift)
                                ? TextButton.icon(
                                    onPressed: () => setState(
                                        () => _showExtraAfternoonShift = true),
                                    icon: const Icon(Icons.add_rounded, size: 16),
                                    label: Text(
                                      loc.translate('addAfternoonShiftAction'),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 10),
                          if (morningClass != null || !hasBothShifts || morningToday != null)
                            _buildShiftCard(
                              p: p,
                              loc: loc,
                              shift: 'morning',
                              assignedClass: morningClass,
                              todayRecord: morningToday,
                            ),
                          if (hasBothShifts) ...[
                            const SizedBox(height: 12),
                            _buildShiftCard(
                              p: p,
                              loc: loc,
                              shift: 'afternoon',
                              assignedClass: afternoonClass,
                              todayRecord: afternoonToday,
                            ),
                          ],
                          const SizedBox(height: 22),
                          ProSectionHeader(
                            title: loc.translate('attendanceHistoryTitle'),
                            subtitle: myRecords.isNotEmpty
                                ? loc.tr('recordsCountMeta', {
                                    'count': '${myRecords.length}',
                                  })
                                : null,
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  if (myRecords.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 124),
                      sliver: SliverToBoxAdapter(
                        child: ProEmptyState(
                          icon: Icons.fact_check_outlined,
                          title: loc.translate('noTeacherAttendanceYetTitle'),
                          message: loc.translate('noTeacherAttendanceYetDesc'),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 124),
                      sliver: SliverList.builder(
                        itemCount: myRecords.length,
                        itemBuilder: (context, idx) {
                          final rec = myRecords[idx];
                          final sColor = _statusColor(rec.status, p);
                          return RepaintBoundary(
                            key: ValueKey('ta_${rec.id}'),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ProCard(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: sColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        rec.isAfternoon
                                            ? Icons.wb_twilight_rounded
                                            : Icons.wb_sunny_outlined,
                                        size: 20,
                                        color: sColor,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${rec.sessionDateKey} • ${rec.isAfternoon ? loc.translate('afternoonShiftLabel') : loc.translate('morningShiftLabel')}',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: p.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${loc.tr('checkedInAtTime', {'time': _formatTime(rec.checkedInAt)})}${rec.halaqahName != null && rec.halaqahName!.isNotEmpty ? ' • ${rec.halaqahName}' : ''}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: p.inkSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ProStatusPill(
                                      label: loc
                                          .localizedTeacherAttendanceStatus(
                                              rec.status),
                                      color: sColor,
                                      showDot: true,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStat(String label, String val, Color valueColor) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            val,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.76),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.18),
    );
  }

  Widget _buildShiftCard({
    required AppPalette p,
    required AppLocalizations loc,
    required String shift,
    required Halaqah? assignedClass,
    required TeacherAttendanceRecord? todayRecord,
  }) {
    final isAfternoon = shift == 'afternoon';
    final isBusy = _submittingShifts.contains(shift);
    final shiftTitle = isAfternoon
        ? loc.translate('afternoonShiftLabel')
        : loc.translate('morningShiftLabel');

    return ProCard(
      accentStripeColor: todayRecord != null
          ? _statusColor(todayRecord.status, p)
          : (isAfternoon ? p.gold : p.primary),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (isAfternoon ? p.gold : p.primary).withOpacity(0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              isAfternoon ? Icons.wb_twilight_rounded : Icons.wb_sunny_rounded,
              color: isAfternoon ? p.gold : p.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shiftTitle,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                if (assignedClass != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    assignedClass.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.inkSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (todayRecord != null) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        loc.tr('checkedInAtTime', {
                          'time': _formatTime(todayRecord.checkedInAt),
                        }),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.primary,
                        ),
                      ),
                      ProStatusPill(
                        label: loc.localizedTeacherAttendanceStatus(
                            todayRecord.status),
                        color: _statusColor(todayRecord.status, p),
                        showDot: true,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (todayRecord == null) ...[
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: isBusy
                  ? null
                  : () => _checkIn(
                        shift: shift,
                        halaqahId: assignedClass?.id,
                        halaqahName: assignedClass?.name,
                      ),
              icon: isBusy
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.fingerprint_rounded, size: 17),
              label: Text(loc.translate('logAttendanceAction')),
              style: ElevatedButton.styleFrom(
                backgroundColor: isAfternoon ? p.gold : p.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
