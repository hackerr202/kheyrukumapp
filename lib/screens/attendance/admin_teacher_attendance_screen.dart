import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/halaqah.dart';
import '../../core/models/teacher_attendance.dart';
import '../../core/services/halaqah_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/teacher_attendance_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/surah_names.dart';
import '../../widgets/pro_ui_kit.dart';

/// Dedicated Admin / Superadmin Teacher Attendance Approval & Performance Reports screen.
/// Features:
/// - Tab 1: Daily Shift Review (Approve Present / Late / Decline with exact check-in timestamps)
/// - Tab 2: Weekly & Monthly Performance Reports across Morning / Afternoon / All shifts
class AdminTeacherAttendanceScreen extends StatefulWidget {
  const AdminTeacherAttendanceScreen({super.key});

  @override
  State<AdminTeacherAttendanceScreen> createState() =>
      _AdminTeacherAttendanceScreenState();
}

class _AdminTeacherAttendanceScreenState
    extends State<AdminTeacherAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _shiftFilter = 'all'; // 'all' | 'morning' | 'afternoon'
  String _reportPeriod = 'monthly'; // 'weekly' | 'monthly'
  DateTime _reportAnchorDate = DateTime.now();
  final Set<String> _busyIds = <String>{};
  List<Map<String, String>> _teachers = const [];
  bool _loadingTeachers = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTeachers();
    TeacherAttendanceService.instance.fetchFromCloud();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTeachers() async {
    final client = SupabaseService.instance.client;
    if (client == null) return;
    setState(() => _loadingTeachers = true);
    try {
      final res = await client
          .from('profiles')
          .select('id, full_name, email')
          .eq('role', 'teacher')
          .or('is_suspended.is.null,is_suspended.eq.false')
          .order('full_name', ascending: true);
      if (res is List && mounted) {
        setState(() {
          _teachers = res
              .whereType<Map>()
              .map((r) => {
                    'id': r['id']?.toString() ?? '',
                    'full_name': r['full_name']?.toString().trim().isNotEmpty == true
                        ? r['full_name'].toString().trim()
                        : (r['email']?.toString() ?? 'Ustaz'),
                  })
              .where((t) => t['id']!.isNotEmpty)
              .toList();
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingTeachers = false);
    }
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      _loadTeachers(),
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

  Future<void> _review(TeacherAttendanceRecord rec, String status) async {
    if (_busyIds.contains(rec.id)) return;
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    setState(() => _busyIds.add(rec.id));
    try {
      await TeacherAttendanceService.instance.reviewAttendance(
        recordId: rec.id,
        status: status,
      );
      if (mounted) {
        HapticFeedback.selectionClick();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              loc.tr('teacherAttendanceReviewedMsg', {
                'name': SurahNames.toTitleCase(rec.teacherName),
                'status': loc.localizedTeacherAttendanceStatus(status),
              }),
            ),
            backgroundColor: _statusColor(status, p),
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
      if (mounted) setState(() => _busyIds.remove(rec.id));
    }
  }

  Future<void> _adminMarkShift({
    required String teacherId,
    required String teacherName,
    required String shift,
    required String status,
    Halaqah? halaqah,
  }) async {
    final key = '${teacherId}_$shift';
    if (_busyIds.contains(key)) return;
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    setState(() => _busyIds.add(key));
    try {
      await TeacherAttendanceService.instance.adminRecordAttendance(
        teacherId: teacherId,
        teacherName: teacherName,
        sessionDate: _selectedDate,
        shift: shift,
        halaqahId: halaqah?.id,
        halaqahName: halaqah?.name,
        status: status,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              loc.tr('teacherAttendanceReviewedMsg', {
                'name': SurahNames.toTitleCase(teacherName),
                'status': loc.localizedTeacherAttendanceStatus(status),
              }),
            ),
            backgroundColor: _statusColor(status, p),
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
      if (mounted) setState(() => _busyIds.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: p.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(loc.translate('teacherAttendanceTitle')),
        bottom: TabBar(
          controller: _tabController,
          labelColor: p.primary,
          unselectedLabelColor: p.inkSecondary,
          indicatorColor: p.primary,
          tabs: [
            Tab(text: loc.translate('dailyReviewTab')),
            Tab(text: loc.translate('reportsTab')),
          ],
        ),
      ),
      body: StreamBuilder<List<TeacherAttendanceRecord>>(
        stream: TeacherAttendanceService.instance.recordsStream,
        initialData: TeacherAttendanceService.instance.allRecords,
        builder: (context, snapshot) {
          final records =
              snapshot.data ?? TeacherAttendanceService.instance.allRecords;
          return TabBarView(
            controller: _tabController,
            children: [
              _buildDailyReviewTab(context, p, loc, records),
              _buildReportsTab(context, p, loc, records),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDailyReviewTab(
    BuildContext context,
    AppPalette p,
    AppLocalizations loc,
    List<TeacherAttendanceRecord> allRecords,
  ) {
    final dateKey = _selectedDate.toIso8601String().substring(0, 10);
    final dayRecords = allRecords.where((r) {
      if (r.sessionDateKey != dateKey) return false;
      if (_shiftFilter != 'all' && r.shift != _shiftFilter) return false;
      return true;
    }).toList();

    int pendingCount = 0;
    int presentCount = 0;
    int lateCount = 0;
    int absentCount = 0;
    for (final r in dayRecords) {
      if (r.isPending) pendingCount++;
      if (r.isPresent) presentCount++;
      if (r.isLate) lateCount++;
      if (r.isAbsent || r.isRejected) absentCount++;
    }

    final loggedKeys = {
      for (final r in dayRecords) '${r.teacherId}_${r.shift}',
    };
    final missingEntries = <({
      String teacherId,
      String teacherName,
      String shift,
      Halaqah? halaqah,
    })>[];

    for (final t in _teachers) {
      final tid = t['id'] ?? '';
      final tname = t['full_name'] ?? 'Ustaz';
      final classes = HalaqahService.instance.getHalaqahsForTeacher(tid);
      final shifts = classes.isEmpty
          ? ['morning']
          : classes.map((h) => h.shift).toSet().toList();
      for (final sh in shifts) {
        if (_shiftFilter != 'all' && sh != _shiftFilter) continue;
        if (!loggedKeys.contains('${tid}_$sh')) {
          Halaqah? cls;
          for (final c in classes) {
            if (c.shift == sh) {
              cls = c;
              break;
            }
          }
          missingEntries.add((
            teacherId: tid,
            teacherName: tname,
            shift: sh,
            halaqah: cls,
          ));
        }
      }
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProHeroCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: () => setState(() {
                                _selectedDate = _selectedDate
                                    .subtract(const Duration(days: 1));
                              }),
                              icon: const Icon(Icons.chevron_left_rounded,
                                  color: Colors.white),
                            ),
                            InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _selectedDate,
                                  firstDate: DateTime(2024),
                                  lastDate: DateTime(2032),
                                );
                                if (mounted && picked != null) {
                                  setState(() => _selectedDate = picked);
                                }
                              },
                              child: Column(
                                children: [
                                  Text(
                                    loc
                                        .translate('dailyReviewTab')
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                      color: AppColors.goldWarm,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    dateKey,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() {
                                _selectedDate =
                                    _selectedDate.add(const Duration(days: 1));
                              }),
                              icon: const Icon(Icons.chevron_right_rounded,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              _heroStat(
                                loc.translate('pendingApprovalShort'),
                                '$pendingCount',
                                AppColors.goldWarm,
                              ),
                              _heroDiv(),
                              _heroStat(
                                loc.present,
                                '$presentCount',
                                const Color(0xFF4ADE80),
                              ),
                              _heroDiv(),
                              _heroStat(
                                loc.lateStatus,
                                '$lateCount',
                                Colors.white,
                              ),
                              _heroDiv(),
                              _heroStat(
                                loc.absent,
                                '$absentCount',
                                const Color(0xFFFCA5A5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildShiftFilterBar(p, loc),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (dayRecords.isEmpty && missingEntries.isEmpty && !_loadingTeachers)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              sliver: SliverToBoxAdapter(
                child: ProEmptyState(
                  icon: Icons.fact_check_outlined,
                  title: loc.translate('noTeacherAttendanceYetTitle'),
                  message: loc.translate('noAdminTeacherAttendanceDesc'),
                ),
              ),
            ),
          if (dayRecords.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.builder(
                itemCount: dayRecords.length,
                itemBuilder: (context, idx) {
                  final rec = dayRecords[idx];
                  final isBusy = _busyIds.contains(rec.id);
                  final sColor = _statusColor(rec.status, p);
                  return RepaintBoundary(
                    key: ValueKey('adm_ta_${rec.id}'),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ProCard(
                        accentStripeColor: sColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ProAvatar(
                                  name: rec.teacherName,
                                  radius: 20,
                                  color: sColor,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        SurahNames.toTitleCase(rec.teacherName),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${rec.isAfternoon ? loc.translate('afternoonShiftLabel') : loc.translate('morningShiftLabel')} • ${loc.tr('checkedInAtTime', {'time': _formatTime(rec.checkedInAt)})}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.inkSecondary,
                                        ),
                                      ),
                                      if (rec.halaqahName != null &&
                                          rec.halaqahName!.isNotEmpty)
                                        Text(
                                          rec.halaqahName!,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: p.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                ProStatusPill(
                                  label: loc.localizedTeacherAttendanceStatus(
                                      rec.status),
                                  color: sColor,
                                  showDot: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: isBusy
                                        ? null
                                        : () => _review(rec, 'absent'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: p.danger,
                                      side: BorderSide(
                                          color: p.danger.withOpacity(0.5)),
                                    ),
                                    child: Text(loc.absent,
                                        style: const TextStyle(fontSize: 12)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: isBusy
                                        ? null
                                        : () => _review(rec, 'late'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: p.warning,
                                      side: BorderSide(
                                          color: p.warning.withOpacity(0.5)),
                                    ),
                                    child: Text(loc.lateStatus,
                                        style: const TextStyle(fontSize: 12)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    onPressed: isBusy
                                        ? null
                                        : () => _review(rec, 'present'),
                                    icon: const Icon(Icons.check_rounded,
                                        size: 15),
                                    label: Text(
                                      loc.translate('approveAction'),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: p.success,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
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
          if (missingEntries.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              sliver: SliverToBoxAdapter(
                child: ProSectionHeader(
                  title: loc.translate('notCheckedInSectionTitle'),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              sliver: SliverList.builder(
                itemCount: missingEntries.length,
                itemBuilder: (context, idx) {
                  final item = missingEntries[idx];
                  final key = '${item.teacherId}_${item.shift}';
                  final isBusy = _busyIds.contains(key);
                  return RepaintBoundary(
                    key: ValueKey('miss_$key'),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ProCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    SurahNames.toTitleCase(item.teacherName),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: p.ink,
                                    ),
                                  ),
                                  Text(
                                    '${item.shift == 'afternoon' ? loc.translate('afternoonShiftLabel') : loc.translate('morningShiftLabel')}${item.halaqah != null ? ' • ${item.halaqah!.name}' : ''}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: isBusy
                                  ? null
                                  : () => _adminMarkShift(
                                        teacherId: item.teacherId,
                                        teacherName: item.teacherName,
                                        shift: item.shift,
                                        status: 'absent',
                                        halaqah: item.halaqah,
                                      ),
                              child: Text(loc.absent,
                                  style: TextStyle(color: p.danger)),
                            ),
                            ElevatedButton(
                              onPressed: isBusy
                                  ? null
                                  : () => _adminMarkShift(
                                        teacherId: item.teacherId,
                                        teacherName: item.teacherName,
                                        shift: item.shift,
                                        status: 'present',
                                        halaqah: item.halaqah,
                                      ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: p.primary,
                                foregroundColor: p.onPrimary,
                              ),
                              child: Text(loc.present),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 36)),
        ],
      ),
    );
  }

  Widget _buildReportsTab(
    BuildContext context,
    AppPalette p,
    AppLocalizations loc,
    List<TeacherAttendanceRecord> allRecords,
  ) {
    final DateTime rangeStart;
    final DateTime rangeEnd;
    final String rangeLabel;

    if (_reportPeriod == 'weekly') {
      final weekdayOffset = _reportAnchorDate.weekday - 1;
      rangeStart = DateTime(
        _reportAnchorDate.year,
        _reportAnchorDate.month,
        _reportAnchorDate.day - weekdayOffset,
      );
      rangeEnd = rangeStart.add(const Duration(days: 6));
      rangeLabel =
          '${rangeStart.toIso8601String().substring(0, 10)} → ${rangeEnd.toIso8601String().substring(0, 10)}';
    } else {
      rangeStart =
          DateTime(_reportAnchorDate.year, _reportAnchorDate.month, 1);
      rangeEnd =
          DateTime(_reportAnchorDate.year, _reportAnchorDate.month + 1, 0);
      rangeLabel = loc.formatMonthYear(rangeStart);
    }

    final summaries = TeacherAttendanceService.instance.computeReport(
      startDate: rangeStart,
      endDate: rangeEnd,
      teachers: _teachers,
      shiftFilter: _shiftFilter,
    );

    int totalPresent = 0;
    int totalLate = 0;
    int totalAbsent = 0;
    for (final s in summaries) {
      totalPresent += s.presentCount;
      totalLate += s.lateCount;
      totalAbsent += s.absentCount + s.rejectedCount;
    }
    final denom = totalPresent + totalLate + totalAbsent;
    final overallRate =
        denom > 0 ? (((totalPresent + totalLate) / denom) * 100.0) : 0.0;

    return RefreshIndicator(
      color: p.primary,
      onRefresh: _handleRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Weekly / Monthly toggle
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        for (final mode in ['weekly', 'monthly'])
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _reportPeriod = mode),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  color: _reportPeriod == mode
                                      ? p.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  mode == 'weekly'
                                      ? loc.translate('weeklyReportTab')
                                      : loc.translate('monthlyReportTab'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _reportPeriod == mode
                                        ? p.onPrimary
                                        : p.inkSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProHeroCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: () => setState(() {
                                _reportAnchorDate = _reportPeriod == 'weekly'
                                    ? _reportAnchorDate
                                        .subtract(const Duration(days: 7))
                                    : DateTime(_reportAnchorDate.year,
                                        _reportAnchorDate.month - 1, 1);
                              }),
                              icon: const Icon(Icons.chevron_left_rounded,
                                  color: Colors.white),
                            ),
                            Expanded(
                              child: Text(
                                rangeLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() {
                                _reportAnchorDate = _reportPeriod == 'weekly'
                                    ? _reportAnchorDate
                                        .add(const Duration(days: 7))
                                    : DateTime(_reportAnchorDate.year,
                                        _reportAnchorDate.month + 1, 1);
                              }),
                              icon: const Icon(Icons.chevron_right_rounded,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              _heroStat(
                                loc.translate('attendanceRateShort'),
                                '${overallRate.toStringAsFixed(0)}%',
                                AppColors.goldWarm,
                              ),
                              _heroDiv(),
                              _heroStat(
                                loc.present,
                                '$totalPresent',
                                const Color(0xFF4ADE80),
                              ),
                              _heroDiv(),
                              _heroStat(loc.lateStatus, '$totalLate', Colors.white),
                              _heroDiv(),
                              _heroStat(
                                loc.absent,
                                '$totalAbsent',
                                const Color(0xFFFCA5A5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildShiftFilterBar(p, loc),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (summaries.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              sliver: SliverToBoxAdapter(
                child: ProEmptyState(
                  icon: Icons.bar_chart_rounded,
                  title: loc.translate('noTeacherAttendanceYetTitle'),
                  message: loc.translate('noAdminTeacherAttendanceDesc'),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              sliver: SliverList.builder(
                itemCount: summaries.length,
                itemBuilder: (context, idx) {
                  final s = summaries[idx];
                  final rateColor = s.attendanceRate >= 85
                      ? p.success
                      : (s.attendanceRate >= 65 ? p.warning : p.danger);
                  return RepaintBoundary(
                    key: ValueKey('rep_${s.teacherId}'),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ProCard(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ProAvatar(
                                  name: s.teacherName,
                                  radius: 20,
                                  color: rateColor,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        SurahNames.toTitleCase(s.teacherName),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        loc.tr('avgCheckInMeta', {
                                          'time': s.formattedAverageCheckIn,
                                          'm': '${s.morningCount}',
                                          'a': '${s.afternoonCount}',
                                        }),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: p.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ProStatusPill(
                                  label:
                                      '${s.attendanceRate.toStringAsFixed(0)}%',
                                  color: rateColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                ProStatusPill(
                                  label: '${loc.present}: ${s.presentCount}',
                                  color: p.success,
                                ),
                                ProStatusPill(
                                  label: '${loc.lateStatus}: ${s.lateCount}',
                                  color: p.warning,
                                ),
                                ProStatusPill(
                                  label:
                                      '${loc.absent}: ${s.absentCount + s.rejectedCount}',
                                  color: p.danger,
                                ),
                                if (s.pendingCount > 0)
                                  ProStatusPill(
                                    label:
                                        '${loc.pending}: ${s.pendingCount}',
                                    color: p.gold,
                                  ),
                              ],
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
  }

  Widget _buildShiftFilterBar(AppPalette p, AppLocalizations loc) {
    return Row(
      children: [
        for (final item in [
          ('all', loc.translate('allShiftsLabel')),
          ('morning', loc.translate('morningShiftLabel')),
          ('afternoon', loc.translate('afternoonShiftLabel')),
        ])
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              label: Text(item.$2, style: const TextStyle(fontSize: 12)),
              selected: _shiftFilter == item.$1,
              onSelected: (_) => setState(() => _shiftFilter = item.$1),
            ),
          ),
      ],
    );
  }

  Widget _heroStat(String label, String val, Color valueColor) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            val,
            style: TextStyle(
              fontSize: 19,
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
              fontSize: 10.5,
              color: Colors.white.withOpacity(0.78),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroDiv() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.18),
    );
  }
}
