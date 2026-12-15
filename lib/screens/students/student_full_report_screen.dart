import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/attendance.dart';
import '../../core/models/hifz_record.dart';
import '../../core/models/payment.dart';
import '../../core/models/student.dart';
import '../../core/services/auth_session_service.dart';
import '../../core/services/payment_service.dart';
import '../../core/services/student_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/ethiopian_date_helper.dart';
import '../../core/utils/surah_names.dart';
import '../../widgets/add_student_dialog.dart';
import '../../widgets/log_hifz_dialog.dart';
import '../../widgets/pro_ui_kit.dart';

/// Comprehensive Student Status Report for Administrators & Teachers:
/// combines background/demographics, attendance rate & full log, structured
/// daily Hifz logs (`public.hifz_records`), weekly reports, and tuition status.
class StudentFullReportScreen extends StatefulWidget {
  final String studentId;
  final Future<void> Function(Student student)? onMarkAttendance;
  final Future<void> Function(Student student)? onWeeklyReport;

  const StudentFullReportScreen({
    super.key,
    required this.studentId,
    this.onMarkAttendance,
    this.onWeeklyReport,
  });

  @override
  State<StudentFullReportScreen> createState() =>
      _StudentFullReportScreenState();
}

class _StudentFullReportScreenState extends State<StudentFullReportScreen> {
  String _selectedTab = 'attendance'; // 'attendance' | 'hifz' | 'reports'
  String _attendancePeriod = 'all'; // 'all' | '30d' | '7d'
  String _hifzTypeFilter = 'all'; // 'all' | 'sabaq' | 'sabqi' | 'manzil'

  Future<void> _refresh() async {
    await Future.wait([
      StudentService.instance.refreshAll(),
      PaymentService.instance.refresh(),
    ]);
  }

  List<AttendanceRecord> _filterAttendance(List<AttendanceRecord> raw) {
    final sorted = List<AttendanceRecord>.from(raw)
      ..sort((a, b) => b.date.compareTo(a.date));
    if (_attendancePeriod == 'all') return sorted;
    final days = _attendancePeriod == '7d' ? 7 : 30;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return sorted.where((r) => !r.date.isBefore(cutoff)).toList();
  }

  List<HifzRecord> _filterHifz(List<HifzRecord> raw) {
    final sorted = List<HifzRecord>.from(raw)
      ..sort((a, b) {
        final cmp = b.sessionDate.compareTo(a.sessionDate);
        return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
      });
    if (_hifzTypeFilter == 'all') return sorted;
    return sorted
        .where((r) => r.sessionType.toLowerCase() == _hifzTypeFilter)
        .toList();
  }

  Color _attColor(String status, AppPalette p) {
    switch (status.toLowerCase()) {
      case 'present':
        return p.success;
      case 'late':
        return p.warning;
      case 'excused':
        return p.excused;
      default:
        return p.danger;
    }
  }

  Color _ratingColor(String rating, AppPalette p) {
    final normalized = HifzRecord.normalizeRating(rating);
    switch (normalized) {
      case 'excellent':
        return p.success;
      case 'very_good':
        return p.primary;
      case 'good':
        return p.gold;
      default:
        return p.danger;
    }
  }

  String _localizedSessionType(String type, AppLocalizations loc) {
    switch (HifzRecord.normalizeSessionType(type)) {
      case 'sabqi':
        return loc.translate('hifzTypeSabqi');
      case 'manzil':
        return loc.translate('hifzTypeManzil');
      default:
        return loc.translate('hifzTypeSabaq');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final isAdmin = AuthSessionService.instance.isAdmin;
    final canLog = isAdmin || AuthSessionService.instance.isTeacher;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        elevation: 0,
        title: Text(
          loc.translate('fullStudentReportTitle'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: p.ink,
          ),
        ),
      ),
      body: StreamBuilder<List<Student>>(
        stream: StudentService.instance.studentsStream,
        initialData: StudentService.instance.allStudents,
        builder: (context, stuSnap) {
          final allStudents =
              stuSnap.data ?? StudentService.instance.allStudents;
          final matches = allStudents.where((s) => s.id == widget.studentId);
          if (matches.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ProEmptyState(
                  icon: Icons.person_off_outlined,
                  title: loc.none,
                  message: loc.translate('noEnrolledStudentsHalaqahMsg'),
                ),
              ),
            );
          }
          final student = matches.first;

          return StreamBuilder<Map<String, List<AttendanceRecord>>>(
            stream: StudentService.instance.attendanceStream,
            initialData: {
              student.id:
                  StudentService.instance.getAttendanceForStudent(student.id),
            },
            builder: (context, attSnap) {
              return StreamBuilder<Map<String, List<HifzRecord>>>(
                stream: StudentService.instance.hifzStream,
                initialData: {
                  student.id:
                      StudentService.instance.getHifzLogsForStudent(student.id),
                },
                builder: (context, hifzSnap) {
                  return StreamBuilder<List<MonthlyPayment>>(
                    stream: PaymentService.instance.paymentsStream,
                    initialData: PaymentService.instance.allPayments,
                    builder: (context, _) {
                      final attAll = StudentService.instance
                          .getAttendanceForStudent(student.id);
                      final hifzAll = StudentService.instance
                          .getHifzLogsForStudent(student.id);
                      final weeklyReports = StudentService.instance
                          .getWeeklyReportsForStudent(student.id);
                      final studentPayments = PaymentService.instance
                          .getPaymentsForStudent(student.id);

                      final filteredAtt = _filterAttendance(attAll);
                      final filteredHifz = _filterHifz(hifzAll);

                      final totalAtt = filteredAtt.length;
                      final presentCnt = filteredAtt
                          .where((a) => a.isPresent)
                          .length;
                      final lateCnt = filteredAtt.where((a) => a.isLate).length;
                      final absentCnt =
                          filteredAtt.where((a) => a.isAbsent).length;
                      final excusedCnt =
                          filteredAtt.where((a) => a.isExcused).length;
                      final attRate = totalAtt > 0
                          ? (((presentCnt + lateCnt) / totalAtt) * 100)
                              .round()
                          : 0;

                      final hasLoggedHifz = hifzAll.isNotEmpty ||
                          weeklyReports.isNotEmpty ||
                          !(student.currentJuz == 30 &&
                              (student.currentSurah == 1 ||
                                  student.currentSurah == 78) &&
                              student.currentAyah == 1);

                      final validatedSurah = SurahNames.validatedSurahForJuz(
                        student.currentJuz,
                        student.currentSurah,
                      );
                      final surahDisplay = SurahNames.nameFor(
                        validatedSurah,
                        languageCode: loc.locale.languageCode,
                      );
                      final displayName =
                          SurahNames.toTitleCase(student.fullName);
                      final genderLabel = loc.localizedGender(student.gender);
                      final latestPay = studentPayments.isNotEmpty
                          ? studentPayments.first
                          : null;

                      final totalMistakes = filteredHifz.fold<int>(
                        0,
                        (acc, r) => acc + r.mistakesCount,
                      );

                      return RefreshIndicator(
                        color: p.primary,
                        onRefresh: _refresh,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                              sliver: SliverList.list(
                                children: [
                                  // 1. Hero Student Overview Card
                                  ProHeroCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            ProAvatar(
                                              name: displayName,
                                              radius: 26,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    displayName,
                                                    style: const TextStyle(
                                                      fontSize: 19,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Colors.white,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 5),
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    children: [
                                                      _heroBadge(
                                                          student.halaqahName),
                                                      if (student.age > 0)
                                                        _heroBadge(
                                                          loc.tr('ageYearsShort',
                                                              {
                                                            'age':
                                                                '${student.age}'
                                                          }),
                                                        ),
                                                      if (genderLabel != null)
                                                        _heroBadge(genderLabel),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 14),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.11),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withOpacity(0.16),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.auto_stories_rounded,
                                                size: 18,
                                                color: AppColors.goldWarm,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  hasLoggedHifz
                                                      ? loc.tr(
                                                          'juzSurahAyahSummary',
                                                          {
                                                            'juz':
                                                                '${student.currentJuz}',
                                                            'surah':
                                                                surahDisplay,
                                                            'ayah':
                                                                '${student.currentAyah}',
                                                          },
                                                        )
                                                      : loc.translate(
                                                          'noRecitationLoggedYet'),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Row(
                                          children: [
                                            _heroMetric(
                                              '$attRate%',
                                              loc.translate(
                                                  'attendanceRateShort'),
                                              const Color(0xFF4ADE80),
                                            ),
                                            _heroDivider(),
                                            _heroMetric(
                                              '${attAll.where((a) => a.isPresent || a.isLate).length}/${attAll.length}',
                                              loc.translate(
                                                  'attendanceShortTab'),
                                              Colors.white,
                                            ),
                                            _heroDivider(),
                                            _heroMetric(
                                              '${hifzAll.length}',
                                              loc.translate(
                                                  'hifzSessionsCountLabel'),
                                              AppColors.goldWarm,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // 2. Quick Actions Bar (Admin / Teacher)
                                  if (canLog) ...[
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: () async {
                                            HapticFeedback.selectionClick();
                                            await LogHifzDialog.show(
                                              context,
                                              student: student,
                                            );
                                            if (mounted) setState(() {});
                                          },
                                          icon: const Icon(
                                              Icons.menu_book_rounded,
                                              size: 16),
                                          label: Text(
                                              loc.translate('logHifzAction')),
                                        ),
                                        if (widget.onMarkAttendance != null)
                                          OutlinedButton.icon(
                                            onPressed: () async {
                                              HapticFeedback.selectionClick();
                                              await widget
                                                  .onMarkAttendance!(student);
                                              if (mounted) setState(() {});
                                            },
                                            icon: const Icon(
                                              Icons
                                                  .check_circle_outline_rounded,
                                              size: 16,
                                            ),
                                            label: Text(loc.translate(
                                                'attendanceShortTab')),
                                          ),
                                        if (widget.onWeeklyReport != null)
                                          OutlinedButton.icon(
                                            onPressed: () async {
                                              HapticFeedback.selectionClick();
                                              await widget
                                                  .onWeeklyReport!(student);
                                              if (mounted) setState(() {});
                                            },
                                            icon: const Icon(
                                              Icons.assignment_outlined,
                                              size: 16,
                                            ),
                                            label: Text(loc.weeklyReport),
                                          ),
                                        if (isAdmin)
                                          OutlinedButton.icon(
                                            onPressed: () async {
                                              HapticFeedback.selectionClick();
                                              await AddStudentDialog.show(
                                                context,
                                                existingStudent: student,
                                              );
                                              if (mounted) setState(() {});
                                            },
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 16,
                                            ),
                                            label: Text(loc.edit),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                  ],

                                  // 3. Demographics, Education & Registration Card
                                  ProCard(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.badge_outlined,
                                                size: 18, color: p.primary),
                                            const SizedBox(width: 8),
                                            Text(
                                              loc.translate(
                                                  'studentProfileBackgroundTitle'),
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: p.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        _infoRow(
                                          p,
                                          loc.translate('studentCityLabel'),
                                          (student.city != null &&
                                                  student.city!
                                                      .trim()
                                                      .isNotEmpty)
                                              ? student.city!.trim()
                                              : loc.translate(
                                                  'notSpecifiedLabel'),
                                        ),
                                        const SizedBox(height: 7),
                                        _infoRow(
                                          p,
                                          loc.translate('studentWoredaLabel'),
                                          (student.woreda != null &&
                                                  student.woreda!
                                                      .trim()
                                                      .isNotEmpty)
                                              ? student.woreda!.trim()
                                              : loc.translate(
                                                  'notSpecifiedLabel'),
                                        ),
                                        const SizedBox(height: 7),
                                        _infoRow(
                                          p,
                                          loc.translate('educationStatusLabel'),
                                          (student.educationStatus != null &&
                                                  student.educationStatus!
                                                      .trim()
                                                      .isNotEmpty)
                                              ? student.educationStatus!.trim()
                                              : loc.translate(
                                                  'notSpecifiedLabel'),
                                        ),
                                        const SizedBox(height: 7),
                                        _infoRow(
                                          p,
                                          loc.roleParent,
                                          student.parentPhone.isNotEmpty
                                              ? '${student.parentName} • ${student.parentPhone}'
                                              : student.parentName,
                                        ),
                                        const SizedBox(height: 7),
                                        _infoRow(
                                          p,
                                          loc.translate(
                                              'enrollmentStartDateLabel'),
                                          '${student.enrollmentDate.toIso8601String().substring(0, 10)} (${EthiopianDateHelper.format(student.enrollmentDate, loc)})',
                                        ),
                                        const SizedBox(height: 7),
                                        _infoRow(
                                          p,
                                          loc.translate('sponsorshipTierLabel'),
                                          student.isFullySponsored
                                              ? loc.translate(
                                                  'fullSponsorshipLabel')
                                              : (student.isPartiallySponsored
                                                  ? '${loc.translate('partialSponsorshipLabel')} (${loc.formatCurrency(student.netMonthlyPayable)})'
                                                  : '${loc.translate('regularTuitionLabel')} (${loc.formatCurrency(student.monthlyTuitionAmount)})'),
                                        ),
                                        if (latestPay != null) ...[
                                          const SizedBox(height: 7),
                                          _infoRow(
                                            p,
                                            loc.tuitionAndFees,
                                            '${latestPay.displayMonth} • ${loc.localizedPaymentStatus(latestPay.status)}',
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // 4. Section Switcher: Attendance | Hifz Log | Weekly Reports
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        _tabChip(
                                          p: p,
                                          keyId: 'attendance',
                                          label:
                                              '${loc.translate('attendanceShortTab')} (${attAll.length})',
                                          icon: Icons.event_available_rounded,
                                        ),
                                        const SizedBox(width: 8),
                                        _tabChip(
                                          p: p,
                                          keyId: 'hifz',
                                          label:
                                              '${loc.translate('hifzLogTab')} (${hifzAll.length})',
                                          icon: Icons.menu_book_rounded,
                                        ),
                                        const SizedBox(width: 8),
                                        _tabChip(
                                          p: p,
                                          keyId: 'reports',
                                          label:
                                              '${loc.weeklyReports} (${weeklyReports.length})',
                                          icon: Icons.summarize_outlined,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // 5. Active Tab Content
                                  if (_selectedTab == 'attendance') ...[
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        ChoiceChip(
                                          label: Text(
                                              loc.translate('allTimeFilter')),
                                          selected: _attendancePeriod == 'all',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(() =>
                                                  _attendancePeriod = 'all');
                                            }
                                          },
                                        ),
                                        ChoiceChip(
                                          label: Text(loc
                                              .translate('last30DaysFilter')),
                                          selected: _attendancePeriod == '30d',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(() =>
                                                  _attendancePeriod = '30d');
                                            }
                                          },
                                        ),
                                        ChoiceChip(
                                          label: Text(
                                              loc.translate('last7DaysFilter')),
                                          selected: _attendancePeriod == '7d',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(() =>
                                                  _attendancePeriod = '7d');
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        ProStatusPill(
                                          label: '${loc.present}: $presentCnt',
                                          color: p.success,
                                        ),
                                        ProStatusPill(
                                          label: '${loc.lateStatus}: $lateCnt',
                                          color: p.warning,
                                        ),
                                        ProStatusPill(
                                          label: '${loc.absent}: $absentCnt',
                                          color: p.danger,
                                        ),
                                        ProStatusPill(
                                          label: '${loc.excused}: $excusedCnt',
                                          color: p.excused,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    if (filteredAtt.isEmpty)
                                      ProEmptyState(
                                        icon: Icons.event_busy_outlined,
                                        title: loc
                                            .translate('dailyAttendanceTitle'),
                                        message: loc.translate(
                                            'noAttendanceRecordedYet'),
                                      )
                                    else
                                      ...filteredAtt.map((att) {
                                        final c = _attColor(att.status, p);
                                        final dateStr = att.date
                                            .toIso8601String()
                                            .substring(0, 10);
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: ProCard(
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    ProStatusPill(
                                                      label: loc
                                                          .localizedAttendanceStatus(
                                                              att.status),
                                                      color: c,
                                                      showDot: true,
                                                    ),
                                                    Text(
                                                      '$dateStr • ${att.formattedTime}\n${EthiopianDateHelper.format(att.date, loc)}',
                                                      textAlign: TextAlign.end,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: p.inkSecondary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (att.teacherRemarks !=
                                                        null &&
                                                    att.teacherRemarks!
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    att.teacherRemarks!.trim(),
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: p.ink,
                                                    ),
                                                  ),
                                                ],
                                                if (att.markedBy != null &&
                                                    att.markedBy!
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 5),
                                                  Text(
                                                    loc.tr(
                                                        'markedByTeacherMeta', {
                                                      'name':
                                                          att.markedBy!.trim(),
                                                    }),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: p.inkMuted,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                  ] else if (_selectedTab == 'hifz') ...[
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        ChoiceChip(
                                          label: Text(loc.all),
                                          selected: _hifzTypeFilter == 'all',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(
                                                  () => _hifzTypeFilter = 'all');
                                            }
                                          },
                                        ),
                                        ChoiceChip(
                                          label:
                                              Text(loc.translate('hifzTypeSabaq')),
                                          selected: _hifzTypeFilter == 'sabaq',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(() =>
                                                  _hifzTypeFilter = 'sabaq');
                                            }
                                          },
                                        ),
                                        ChoiceChip(
                                          label:
                                              Text(loc.translate('hifzTypeSabqi')),
                                          selected: _hifzTypeFilter == 'sabqi',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(() =>
                                                  _hifzTypeFilter = 'sabqi');
                                            }
                                          },
                                        ),
                                        ChoiceChip(
                                          label: Text(
                                              loc.translate('hifzTypeManzil')),
                                          selected: _hifzTypeFilter == 'manzil',
                                          onSelected: (v) {
                                            if (v) {
                                              setState(() =>
                                                  _hifzTypeFilter = 'manzil');
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    if (filteredHifz.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          ProStatusPill(
                                            label: loc.tr('recordsCountMeta', {
                                              'count': '${filteredHifz.length}',
                                            }),
                                            color: p.primary,
                                          ),
                                          ProStatusPill(
                                            label: loc.tr('totalMistakesMeta', {
                                              'count': '$totalMistakes',
                                            }),
                                            color: totalMistakes == 0
                                                ? p.success
                                                : p.warning,
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    if (filteredHifz.isEmpty)
                                      ProEmptyState(
                                        icon: Icons.menu_book_outlined,
                                        title:
                                            loc.translate('noHifzLogsYetTitle'),
                                        message:
                                            loc.translate('noHifzLogsYetDesc'),
                                      )
                                    else
                                      ...filteredHifz.map((rec) {
                                        final rColor =
                                            _ratingColor(rec.rating, p);
                                        final surahName = SurahNames.nameFor(
                                          rec.surahNumber,
                                          languageCode:
                                              loc.locale.languageCode,
                                        );
                                        final dateStr = rec.sessionDate
                                            .toIso8601String()
                                            .substring(0, 10);
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: ProCard(
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        '${loc.tr('juzNumber', {'juz': '${rec.juzNumber}'})} • $surahName',
                                                        style: TextStyle(
                                                          fontSize: 14.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: p.ink,
                                                        ),
                                                      ),
                                                    ),
                                                    ProStatusPill(
                                                      label: loc
                                                          .localizedTajweedRating(
                                                              rec.ratingLabel),
                                                      color: rColor,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 6,
                                                  children: [
                                                    ProStatusPill(
                                                      label:
                                                          _localizedSessionType(
                                                              rec.sessionType,
                                                              loc),
                                                      color: p.primary,
                                                    ),
                                                    ProStatusPill(
                                                      label: loc.tr(
                                                          'ayahRangeSummary', {
                                                        'from':
                                                            '${rec.ayahStart}',
                                                        'to': '${rec.ayahEnd}',
                                                      }),
                                                      color: p.gold,
                                                    ),
                                                    ProStatusPill(
                                                      label: loc.tr(
                                                          'mistakesBadgeCount',
                                                          {
                                                            'count':
                                                                '${rec.mistakesCount}'
                                                          }),
                                                      color:
                                                          rec.mistakesCount == 0
                                                              ? p.success
                                                              : p.danger,
                                                    ),
                                                  ],
                                                ),
                                                if (rec.tajweedNotes != null &&
                                                    rec.tajweedNotes!
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    rec.tajweedNotes!.trim(),
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      color: p.inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 6),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      '$dateStr • ${EthiopianDateHelper.format(rec.sessionDate, loc)}',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: p.inkMuted,
                                                      ),
                                                    ),
                                                    if (rec.teacherName !=
                                                            null &&
                                                        rec.teacherName!
                                                            .trim()
                                                            .isNotEmpty)
                                                      Text(
                                                        rec.teacherName!.trim(),
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: p.inkSecondary,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                  ] else ...[
                                    if (weeklyReports.isEmpty)
                                      ProEmptyState(
                                        icon: Icons.summarize_outlined,
                                        title: loc.weeklyReports,
                                        message: loc.translate(
                                            'noWeeklyReportsYetDesc'),
                                      )
                                    else
                                      ...weeklyReports.map((rep) {
                                        final rColor =
                                            _ratingColor(rep.tajweedRating, p);
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: ProCard(
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      loc.tr('weekOfDateLabel',
                                                          {
                                                        'date': rep
                                                            .weekStartDate
                                                            .toIso8601String()
                                                            .substring(0, 10),
                                                      }),
                                                      style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: p.ink,
                                                      ),
                                                    ),
                                                    ProStatusPill(
                                                      label: loc
                                                          .localizedTajweedRating(
                                                              rep.tajweedRating),
                                                      color: rColor,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                if (rep.sabaq.isNotEmpty)
                                                  _infoRow(
                                                    p,
                                                    loc.translate(
                                                        'sabaqNewLessonLabel'),
                                                    rep.sabaq,
                                                  ),
                                                if (rep.sabqi.isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  _infoRow(
                                                    p,
                                                    loc.translate(
                                                        'sabqiRecentRevisionLabel'),
                                                    rep.sabqi,
                                                  ),
                                                ],
                                                if (rep.manzil.isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  _infoRow(
                                                    p,
                                                    loc.translate(
                                                        'manzilRetentionLabel'),
                                                    rep.manzil,
                                                  ),
                                                ],
                                                if (rep.teacherRemarks
                                                    .isNotEmpty) ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    rep.teacherRemarks,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      color: p.inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _heroBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _heroMetric(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.18),
    );
  }

  Widget _infoRow(AppPalette p, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.inkMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
        ),
      ],
    );
  }

  Widget _tabChip({
    required AppPalette p,
    required String keyId,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedTab == keyId;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : p.primary,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : p.ink,
        ),
      ),
      selected: selected,
      selectedColor: p.primary,
      backgroundColor: p.surface,
      side: BorderSide(color: selected ? p.primary : p.border),
      showCheckmark: false,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _selectedTab = keyId);
      },
    );
  }
}
