import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/payment.dart';
import '../../core/models/student.dart';
import '../../core/services/auth_session_service.dart';
import '../../core/services/messaging_service.dart';
import '../../core/services/payment_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/student_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/ethiopian_date_helper.dart';
import '../../core/utils/surah_names.dart';
import '../../widgets/pro_shimmer.dart';
import '../../widgets/pro_ui_kit.dart';
import '../messages/chat_screen.dart';

/// Flagship Tuition & Fee Management Screen:
/// - Parents: View active monthly due, copy configured center bank/mobile accounts, upload real receipt screenshots, track status.
/// - Admins: Issue invoices, inspect actual uploaded receipt images, approve/reject with reason, message overdue parents.
class PaymentsScreen extends StatefulWidget {
  final bool embedded;

  const PaymentsScreen({super.key, this.embedded = false});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  String _selectedFilter = 'all';
  String? _selectedPaymentId;
  final Set<String> _busyPaymentIds = <String>{};
  bool _isSendingReminder = false;

  bool get _isSuperAdmin => AuthSessionService.instance.isSuperAdmin;

  Future<void> _handleRefresh() async {
    await PaymentService.instance.refresh(includeChannels: true);
  }

  Future<void> _dispatchMonthlyReminder(
    BuildContext context,
    AppPalette p,
    AppLocalizations loc,
  ) async {
    if (_isSendingReminder) return;
    setState(() => _isSendingReminder = true);
    try {
      await PaymentService.instance.sendMonthlyTuitionReminder(
        loc.formatMonthYear(DateTime.now()),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc.monthlyFeeReminder)),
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
      if (mounted) setState(() => _isSendingReminder = false);
    }
  }

  Future<void> _approvePayment(
    BuildContext context,
    MonthlyPayment payment,
    AppPalette p,
    AppLocalizations loc,
  ) async {
    if (_busyPaymentIds.contains(payment.id)) return;
    setState(() => _busyPaymentIds.add(payment.id));
    try {
      await PaymentService.instance.approvePayment(paymentId: payment.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              loc.tr('paymentApprovedForMsg', {'name': payment.studentName}),
            ),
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
      if (mounted) setState(() => _busyPaymentIds.remove(payment.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    // Fail-closed: only Superadmins and Parents can access payment data or fee registration
    if (!AuthSessionService.instance.canAccessPayments) {
      final restrictedView = Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: ProEmptyState(
            icon: Icons.lock_outline_rounded,
            title: loc.tuitionAndFees,
            message: loc.accessRestrictedFees,
            accentColor: p.gold,
          ),
        ),
      );
      if (widget.embedded) return restrictedView;

      return Scaffold(
        backgroundColor: p.canvas,
        appBar: AppBar(
          backgroundColor: p.surface,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: p.ink),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(loc.tuitionAndFees),
        ),
        body: restrictedView,
      );
    }

    final body = StreamBuilder<List<MonthlyPayment>>(
      stream: PaymentService.instance.paymentsStream,
      initialData: PaymentService.instance.allPayments,
      builder: (context, snapshot) {
        final payments = snapshot.data ?? [];
        if (snapshot.connectionState == ConnectionState.waiting &&
            payments.isEmpty) {
          return const ProCardListSkeleton();
        }

        if (!_isSuperAdmin) {
          final user = SupabaseService.instance.currentUser;
          final parentPayments = PaymentService.instance.getPaymentsForParent(
            user?.id ?? AuthSessionService.instance.userId,
            parentEmail: user?.email ?? AuthSessionService.instance.userEmail,
          );
          return _buildParentView(context, parentPayments, p);
        }

        return _buildAdminView(context, payments, p);
      },
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: p.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(loc.tuitionAndFees),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: p.border),
        ),
        actions: [
          if (_isSuperAdmin) ...[
            TextButton.icon(
              onPressed: () => _showIssueInvoiceDialog(context),
              icon: Icon(Icons.add_circle_outline_rounded,
                  size: 17, color: p.primary),
              label: Text(
                loc.issueFee,
                style: TextStyle(
                  color: p.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
            IconButton(
              icon: _isSendingReminder
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.gold,
                      ),
                    )
                  : Icon(Icons.notifications_active_outlined,
                      size: 20, color: p.gold),
              tooltip: loc.sendMonthlyReminders,
              onPressed: _isSendingReminder
                  ? null
                  : () => _dispatchMonthlyReminder(context, p, loc),
            ),
          ],
        ],
      ),
      body: body,
    );
  }

  // ===========================================================================
  // PARENT VIEW (Virtualized SliverList + Sponsored / Partial Support)
  // ===========================================================================
  Widget _buildParentView(
      BuildContext context, List<MonthlyPayment> payments, AppPalette p) {
    final loc = AppLocalizations.of(context);
    return StreamBuilder<List<Student>>(
      stream: StudentService.instance.studentsStream,
      initialData: StudentService.instance.allStudents,
      builder: (context, _) {
        final children = StudentService.instance.getStudentsForParent(
          AuthSessionService.instance.userId,
          parentEmail: AuthSessionService.instance.userEmail,
        );
        return ValueListenableBuilder<String?>(
          valueListenable: AuthSessionService.instance.selectedChildIdNotifier,
          builder: (context, selectedChildId, _) {
            Student? activeChild;
            if (children.isNotEmpty) {
              activeChild = children.firstWhere(
                (c) => c.id == selectedChildId,
                orElse: () => children.first,
              );
            }

            final sponsoredIds = children
                .where((c) => c.isFullySponsored)
                .map((c) => c.id)
                .toSet();

            MonthlyPayment? rejectedPayment;
            final pendingDues = <MonthlyPayment>[];
            final settledHistory = <MonthlyPayment>[];

            for (final pay in payments) {
              if (pay.isApproved) {
                settledHistory.add(pay);
                continue;
              }
              if (sponsoredIds.contains(pay.studentId)) {
                continue;
              }
              if (pay.isRejected && rejectedPayment == null) {
                rejectedPayment = pay;
              }
              pendingDues.add(pay);
            }

            final isChildSponsored = activeChild?.isFullySponsored == true;
            MonthlyPayment? activePayment;
            if (!isChildSponsored) {
              if (_selectedPaymentId != null) {
                for (final pay in payments) {
                  if (pay.id == _selectedPaymentId &&
                      (activeChild == null || pay.studentId == activeChild.id)) {
                    activePayment = pay;
                    break;
                  }
                }
              }
              if (activePayment == null && activeChild != null) {
                for (final pay in pendingDues) {
                  if (pay.studentId == activeChild.id) {
                    activePayment = pay;
                    break;
                  }
                }
                if (activePayment == null) {
                  for (final pay in settledHistory) {
                    if (pay.studentId == activeChild.id) {
                      activePayment = pay;
                      break;
                    }
                  }
                }
              }
              if (activePayment == null && activeChild == null) {
                if (pendingDues.isNotEmpty) {
                  activePayment = pendingDues.first;
                } else if (payments.isNotEmpty) {
                  activePayment = payments.first;
                }
              }
            }

            const hPad = EdgeInsets.symmetric(horizontal: 20);
            final topPad = widget.embedded ? 8.0 : 16.0;
            final bottomPad = widget.embedded ? 132.0 : 40.0;

            return RefreshIndicator(
              color: p.primary,
              onRefresh: _handleRefresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, topPad, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (children.length > 1) ...[
                            SizedBox(
                              height: 38,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: children.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, idx) {
                                  final child = children[idx];
                                  final isSel = child.id == activeChild?.id;
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _selectedPaymentId = null;
                                      AuthSessionService.instance
                                          .selectChild(child.id);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 13, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: isSel ? p.primary : p.surface,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isSel ? p.primary : p.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            child.isFullySponsored
                                                ? Icons.verified_rounded
                                                : Icons.person_rounded,
                                            size: 14,
                                            color: isSel
                                                ? p.onPrimary
                                                : (child.isFullySponsored
                                                    ? p.gold
                                                    : p.inkMuted),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            SurahNames.toTitleCase(
                                                child.fullName),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: isSel ? p.onPrimary : p.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (!isChildSponsored &&
                              rejectedPayment != null &&
                              rejectedPayment.rejectionReason != null) ...[
                            ProCard(
                              accentStripeColor: p.danger,
                              borderColor: p.danger.withOpacity(0.45),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.error_outline_rounded,
                                      color: p.danger, size: 22),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          loc.translate(
                                              'paymentVerificationRejectedTitle'),
                                          style: TextStyle(
                                            color: p.danger,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          loc.tr('reasonLabelValue', {
                                            'reason':
                                                '${rejectedPayment.rejectionReason}',
                                          }),
                                          style: TextStyle(
                                            color: p.ink,
                                            fontSize: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        ElevatedButton.icon(
                                          onPressed: () =>
                                              _showUploadReceiptDialog(
                                                  context, rejectedPayment!),
                                          icon: const Icon(
                                              Icons.upload_file_rounded,
                                              size: 16),
                                          label: Text(loc.translate(
                                              'reuploadValidReceiptAction')),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: p.danger,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (isChildSponsored && activeChild != null) ...[
                            ProHeroCard(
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
                                                      'sponsorshipStatusTitle')
                                                  .toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.0,
                                                color: AppColors.goldWarm,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              SurahNames.toTitleCase(
                                                  activeChild.fullName),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: AppColors.goldWarm,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.verified_rounded,
                                                size: 13,
                                                color: Color(0xFF102322)),
                                            const SizedBox(width: 5),
                                            Text(
                                              loc.translate(
                                                  'fullSponsorshipLabel'),
                                              style: const TextStyle(
                                                color: Color(0xFF102322),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                            Icons.volunteer_activism_rounded,
                                            color: AppColors.goldWarm,
                                            size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            loc.translate(
                                                'sponsoredStudentBannerDesc'),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              height: 1.4,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ] else if (activePayment != null) ...[
                            ProHeroCard(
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
                                              loc.translate(
                                                  'monthlyTuitionHeader'),
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.0,
                                                color: AppColors.goldWarm,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              activePayment.displayMonth,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                            Text(
                                              loc.tr('studentLineLabel', {
                                                'name': SurahNames.toTitleCase(
                                                    activePayment.studentName),
                                              }),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.white
                                                    .withOpacity(0.84),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _buildStatusBadge(
                                          activePayment.status, p,
                                          onHero: true),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        loc.formatCurrency(
                                            activePayment.amount),
                                        style: const TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          fontFeatures: [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        activePayment.hasSponsorship
                                            ? loc.translate('partialPayableSuffix')
                                            : loc.translate(
                                                'perMonthlyFeeSuffix'),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.white.withOpacity(0.75),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (activePayment.hasSponsorship ||
                                      activePayment.hasRegistrationFee) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        if (activePayment.sponsorshipAmount > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppColors.goldWarm
                                                  .withOpacity(0.22),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              loc.tr(
                                                  'partialSponsorshipBreakdown',
                                                  {
                                                    'base': loc.formatCurrency(
                                                        activePayment
                                                            .baseAmount),
                                                    'sponsored':
                                                        loc.formatCurrency(
                                                            activePayment
                                                                .sponsorshipAmount),
                                                  }),
                                              style: const TextStyle(
                                                color: AppColors.goldWarm,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        if (activePayment.hasRegistrationFee)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withOpacity(0.16),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              loc.tr('includesRegistrationBadge',
                                                  {
                                                    'fee': loc.formatCurrency(
                                                        activePayment
                                                            .registrationFee),
                                                  }),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  if (activePayment.isApproved)
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.14),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.check_circle_rounded,
                                              color: Color(0xFF4ADE80),
                                              size: 18),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              loc.tr('verifiedApprovedByLine', {
                                                'name': activePayment
                                                        .displayReviewerName ??
                                                    loc.translate(
                                                        'centerDirectorFallback'),
                                              }),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else if (activePayment.isSubmitted)
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.14),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.hourglass_top_rounded,
                                              color: AppColors.goldWarm,
                                              size: 18),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              loc.translate(
                                                  'receiptUploadedVerifyingMsg'),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () =>
                                            _showUploadReceiptDialog(
                                                context, activePayment!),
                                        icon: const Icon(
                                            Icons.cloud_upload_rounded,
                                            size: 18),
                                        label: Text(loc.translate(
                                            'uploadReceiptScreenshotAction')),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.goldWarm,
                                          foregroundColor:
                                              const Color(0xFF102322),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 13),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ] else ...[
                            ProEmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: loc.translate('noTuitionDueTitle'),
                              message: loc.translate('noTuitionDueDesc'),
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (!isChildSponsored || pendingDues.isNotEmpty) ...[
                            _buildPaymentChannelsCard(
                              context: context,
                              p: p,
                              allowEdit: false,
                            ),
                            const SizedBox(height: 22),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (pendingDues.isNotEmpty) ...[
                    SliverPadding(
                      padding: hPad,
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ProSectionHeader(
                              title: loc.tr('pendingDuesTitle', {
                                'count': '${pendingDues.length}',
                              }),
                              subtitle: pendingDues.length > 1
                                  ? loc.translate('tapInvoiceToPayHint')
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: hPad,
                      sliver: SliverList.builder(
                        itemCount: pendingDues.length,
                        itemBuilder: (context, index) {
                          final pay = pendingDues[index];
                          return RepaintBoundary(
                            key: ValueKey('pending_${pay.id}'),
                            child: _buildPaymentItemCard(
                              pay,
                              p,
                              isSelected: activePayment?.id == pay.id,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _selectedPaymentId = pay.id;
                                AuthSessionService.instance
                                    .selectChild(pay.studentId);
                                if (pay.studentId == activeChild?.id) {
                                  setState(() {});
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ],
                  if (settledHistory.isNotEmpty) ...[
                    SliverPadding(
                      padding: hPad,
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ProSectionHeader(
                              title: loc.tr('paymentHistoryCount', {
                                'count': '${settledHistory.length}',
                              }),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPad),
                      sliver: SliverList.builder(
                        itemCount: settledHistory.length,
                        itemBuilder: (context, index) {
                          final pay = settledHistory[index];
                          return RepaintBoundary(
                            key: ValueKey('history_${pay.id}'),
                            child: _buildPaymentItemCard(pay, p),
                          );
                        },
                      ),
                    ),
                  ] else
                    SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // ADMIN VIEW (Single-Pass Partition + Virtualized SliverList)
  // ===========================================================================
  Widget _buildAdminView(
      BuildContext context, List<MonthlyPayment> payments, AppPalette p) {
    final loc = AppLocalizations.of(context);
    final pendingReview = <MonthlyPayment>[];
    final overdueList = <MonthlyPayment>[];
    int approvedCount = 0;
    final filteredList = <MonthlyPayment>[];

    for (final pay in payments) {
      if (pay.isSubmitted) pendingReview.add(pay);
      if (pay.isOverdue) overdueList.add(pay);
      if (pay.isApproved) approvedCount++;
      if (_selectedFilter == 'all') {
        if (!pay.isSubmitted && !pay.isOverdue) {
          filteredList.add(pay);
        }
      } else if (pay.status == _selectedFilter) {
        filteredList.add(pay);
      }
    }

    const hPad = EdgeInsets.symmetric(horizontal: 20);
    final topPad = widget.embedded ? 8.0 : 16.0;
    final bottomPad = widget.embedded ? 132.0 : 40.0;

    return RefreshIndicator(
      color: p.primary,
      onRefresh: _handleRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, topPad, 20, 0),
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
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    loc.translate('tuitionOverviewHeader'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                      color: Color(0xFFF6CE6B),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    loc.tuitionAndFees,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 11,
                                    color: Color(0xFFF6CE6B),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    loc.formatTodayDateBanner(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              _buildHeroStatItem(
                                label: loc.translate('toReviewTab'),
                                value: '${pendingReview.length}',
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedFilter = 'submitted');
                                },
                              ),
                              _buildHeroStatDivider(),
                              _buildHeroStatItem(
                                label: loc.overdue,
                                value: '${overdueList.length}',
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedFilter = 'overdue');
                                },
                              ),
                              _buildHeroStatDivider(),
                              _buildHeroStatItem(
                                label: loc.approved,
                                value: '$approvedCount',
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedFilter = 'approved');
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.embedded) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _buildQuickActionCard(
                          p: p,
                          icon: Icons.add_circle_outline_rounded,
                          label: loc.issueFee,
                          subtitle: loc.translate('issueFeeSubtitle'),
                          accent: p.primary,
                          onTap: () => _showIssueInvoiceDialog(context),
                        ),
                        const SizedBox(width: 10),
                        _buildQuickActionCard(
                          p: p,
                          icon: Icons.notifications_active_outlined,
                          label: loc.translate('sendRemindersShort'),
                          subtitle: loc.translate('sendRemindersSubtitle'),
                          accent: p.gold,
                          onTap: _isSendingReminder
                              ? () {}
                              : () => _dispatchMonthlyReminder(
                                  context, p, loc),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  _buildPaymentChannelsCard(
                    context: context,
                    p: p,
                    allowEdit: _isSuperAdmin,
                  ),
                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),
          if (pendingReview.isNotEmpty) ...[
            SliverPadding(
              padding: hPad,
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProSectionHeader(
                      title: loc.tr('receiptsAwaitingReviewTitle', {
                        'count': '${pendingReview.length}',
                      }),
                      trailing: ProStatusPill(
                          label: loc.translate('actionRequiredTag'),
                          color: p.info),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: hPad,
              sliver: SliverList.builder(
                itemCount: pendingReview.length,
                itemBuilder: (context, idx) {
                  final pay = pendingReview[idx];
                  return RepaintBoundary(
                    key: ValueKey('review_${pay.id}'),
                    child: _buildPendingReviewCard(pay, p),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
          ],
          if (overdueList.isNotEmpty) ...[
            SliverPadding(
              padding: hPad,
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProSectionHeader(
                      title: loc.tr('overdueAccountsTitle', {
                        'count': '${overdueList.length}',
                      }),
                      trailing: ProStatusPill(
                          label: loc.translate('pastDueTag'), color: p.danger),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: hPad,
              sliver: SliverList.builder(
                itemCount: overdueList.length,
                itemBuilder: (context, idx) {
                  final pay = overdueList[idx];
                  return RepaintBoundary(
                    key: ValueKey('overdue_${pay.id}'),
                    child: _buildOverdueAccountCard(pay, p),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
          ],
          SliverPadding(
            padding: hPad,
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProSectionHeader(
                    title: loc.tr('tuitionRecordsTitle', {
                      'count': '${payments.length}',
                    }),
                    trailing: widget.embedded
                        ? null
                        : TextButton(
                            onPressed: () => _showIssueInvoiceDialog(context),
                            child: Text(loc.translate('plusIssueTuition')),
                          ),
                  ),
                  const SizedBox(height: 10),
                  if (payments.isEmpty)
                    ProEmptyState(
                      icon: Icons.payments_outlined,
                      title: loc.translate('noTuitionIssuedTitle'),
                      message: loc.translate('noTuitionIssuedDesc'),
                      actionLabel: loc.translate('createInvoiceAction'),
                      onAction: () => _showIssueInvoiceDialog(context),
                    )
                  else ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(loc.allPayments, 'all', p),
                          _buildFilterChip(loc.submitted, 'submitted', p),
                          _buildFilterChip(loc.approved, 'approved', p),
                          _buildFilterChip(loc.rejected, 'rejected', p),
                          _buildFilterChip(loc.pending, 'pending', p),
                          _buildFilterChip(loc.overdue, 'overdue', p),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
          if (payments.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPad),
              sliver: SliverList.builder(
                itemCount: filteredList.length,
                itemBuilder: (context, idx) {
                  final pay = filteredList[idx];
                  return RepaintBoundary(
                    key: ValueKey('all_${pay.id}'),
                    child: _buildPaymentItemCard(pay, p),
                  );
                },
              ),
            )
          else
            SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
        ],
      ),
    );
  }

  Widget _buildPendingReviewCard(MonthlyPayment payment, AppPalette p) {
    final loc = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ProCard(
        borderColor: p.info.withOpacity(0.45),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${payment.studentName} (${payment.month})',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        loc.tr('parentContactLine', {
                          'name': payment.parentName,
                          'contact': '',
                        }),
                        style: TextStyle(fontSize: 12, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                Text(
                  loc.formatCurrency(payment.amount),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                    color: p.success,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _showReceiptInspectorDialog(context, payment),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.image_search_rounded, size: 20, color: p.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        loc.translate('receiptAttachedInspect'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.info,
                        ),
                      ),
                    ),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      size: 18,
                      color: p.info,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRejectDialog(context, payment),
                    icon: Icon(Icons.close_rounded, size: 16, color: p.danger),
                    label: Text(
                      loc.translate('rejectAction'),
                      style: TextStyle(
                        color: p.danger,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.danger.withOpacity(0.6)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busyPaymentIds.contains(payment.id)
                        ? null
                        : () => _approvePayment(context, payment, p, loc),
                    icon: _busyPaymentIds.contains(payment.id)
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 16),
                    label: Text(loc.translate('approveAction')),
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
    );
  }

  Widget _buildOverdueAccountCard(MonthlyPayment payment, AppPalette p) {
    final loc = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ProCard(
        accentStripeColor: p.danger,
        borderColor: p.danger.withOpacity(0.4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${payment.studentName} • ${payment.month}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        loc.tr('parentEmailLine', {
                          'name': payment.parentName,
                          'email': payment.parentEmail,
                        }),
                        style: TextStyle(fontSize: 12, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                ProStatusPill(
                    label: loc.translate('overdueUpperTag'), color: p.danger),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busyPaymentIds.contains(payment.id)
                        ? null
                        : () async {
                            setState(() => _busyPaymentIds.add(payment.id));
                            try {
                              await PaymentService.instance
                                  .sendOverdueAlertToAdmin(payment);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    loc.tr('overdueAlertDispatchedMsg', {
                                      'name': payment.parentName,
                                    }),
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      SupabaseService.cleanErrorMessage(e)),
                                  backgroundColor: p.danger,
                                ),
                              );
                            } finally {
                              if (mounted) {
                                setState(() => _busyPaymentIds.remove(payment.id));
                              }
                            }
                          },
                    icon: Icon(Icons.notifications_active_rounded,
                        size: 15, color: p.gold),
                    label: Text(
                      loc.translate('sendAlertAction'),
                      style: TextStyle(fontSize: 12, color: p.gold),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busyPaymentIds.contains(payment.id)
                        ? null
                        : () async {
                            if (payment.parentId.isEmpty) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      loc.tr('noLinkedParentMsg', {
                                        'name': payment.studentName,
                                      }),
                                    ),
                                  ),
                                );
                              }
                              return;
                            }
                            setState(() => _busyPaymentIds.add(payment.id));
                            try {
                              final convo = await MessagingService.instance
                                  .startDirectChatWithParent(
                                parentId: payment.parentId,
                                parentName: payment.parentName,
                              );
                              if (mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      conversationId: convo.id,
                                      conversationTitle: convo.title,
                                      targetRole: 'parent',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        SupabaseService.cleanErrorMessage(e)),
                                    backgroundColor: p.danger,
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _busyPaymentIds.remove(payment.id));
                              }
                            }
                          },
                    icon: Icon(Icons.chat_bubble_outline_rounded,
                        size: 15, color: p.primary),
                    label: Text(
                      loc.translate('messageParentAction'),
                      style: TextStyle(fontSize: 12, color: p.primary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentItemCard(
    MonthlyPayment payment,
    AppPalette p, {
    VoidCallback? onTap,
    bool isSelected = false,
  }) {
    final loc = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ProCard(
        onTap: onTap,
        accentStripeColor: isSelected ? p.primary : null,
        borderColor: isSelected ? p.primary : null,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${payment.displayMonth} — ${SurahNames.toTitleCase(payment.studentName)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: p.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (isSelected) ...[
                  ProStatusPill(
                    label: loc.translate('selectedForPaymentTag'),
                    color: p.primary,
                  ),
                  const SizedBox(width: 6),
                ],
                _buildStatusBadge(payment.status, p),
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                    color: isSelected ? p.primary : p.inkMuted,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        loc.tr('amountLineLabel', {
                          'amount': payment.amount.toStringAsFixed(0),
                        }),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.inkSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (payment.sponsorshipAmount > 0)
                        ProStatusPill(
                          label: loc.translate('partialSponsorshipLabel'),
                          color: p.gold,
                        ),
                      if (payment.hasRegistrationFee)
                        ProStatusPill(
                          label: loc.translate('registrationFeeShortTag'),
                          color: p.info,
                        ),
                    ],
                  ),
                ),
                if (payment.hasReceipt)
                  InkWell(
                    onTap: () => _showReceiptInspectorDialog(context, payment),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_long_rounded,
                              size: 14, color: p.primary),
                          const SizedBox(width: 4),
                          Text(
                            loc.translate('viewReceiptAction'),
                            style: TextStyle(
                              fontSize: 12,
                              color: p.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (payment.isRejected && payment.rejectionReason != null) ...[
              const SizedBox(height: 6),
              Text(
                loc.tr('rejectionReasonQuote', {
                  'reason': '${payment.rejectionReason}',
                }),
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.danger,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentChannelsCard({
    required BuildContext context,
    required AppPalette p,
    required bool allowEdit,
  }) {
    final loc = AppLocalizations.of(context);
    return ValueListenableBuilder<List<CenterPaymentChannel>>(
      valueListenable: PaymentService.instance.paymentChannelsNotifier,
      builder: (context, channels, _) {
        return ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.account_balance_rounded,
                      size: 20, color: p.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      loc.translate('bankAccountsTitle'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: p.ink,
                      ),
                    ),
                  ),
                  if (allowEdit)
                    TextButton.icon(
                      onPressed: () =>
                          _showEditPaymentChannelsDialog(context, channels),
                      icon: Icon(Icons.edit_outlined,
                          size: 16, color: p.primary),
                      label: Text(
                        loc.translate('editPaymentChannelsAction'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.primary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < channels.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildCopyableAccountRow(
                  context: context,
                  p: p,
                  label: loc.translate(channels[i].labelKey),
                  accountName: channels[i].accountName,
                  accountNumber: channels[i].accountNumber,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showEditPaymentChannelsDialog(
    BuildContext context,
    List<CenterPaymentChannel> channels,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => _EditPaymentChannelsDialog(
        channels: channels,
        hostMessenger: ScaffoldMessenger.of(context),
      ),
    );
  }

  Widget _buildCopyableAccountRow({
    required BuildContext context,
    required AppPalette p,
    required String label,
    String accountName = '',
    required String accountNumber,
  }) {
    final loc = AppLocalizations.of(context);
    final cleanHolder = accountName.trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.inkSecondary,
                  ),
                ),
                if (cleanHolder.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    cleanHolder,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: p.inkMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  accountNumber,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: p.ink,
                    letterSpacing: 0.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CopyAccountButton(
            accountNumber: accountNumber,
            label: label,
            copyLabel: loc.copyAction,
            copiedLabel: loc.translate('copiedShortAction'),
            copiedSnackText: loc.tr('copiedLabelMsg', {'label': label}),
            p: p,
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatItem({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.6,
                  height: 1.05,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withOpacity(0.80),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroStatDivider() {
    return Container(
      width: 1,
      height: 32,
      color: Colors.white.withOpacity(0.18),
    );
  }

  Widget _buildQuickActionCard({
    required AppPalette p,
    required IconData icon,
    required String label,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: ProCard(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: p.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, AppPalette p) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: GestureDetector(
        onTap: () => setState(() => _selectedFilter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? p.primary : p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isSelected ? p.primary : p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? p.onPrimary : p.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, AppPalette p, {bool onHero = false}) {
    final loc = AppLocalizations.of(context);
    Color color = onHero ? AppColors.goldWarm : p.gold;
    final label = loc.localizedPaymentStatus(status);

    if (status == 'approved') {
      color = onHero ? const Color(0xFF4ADE80) : p.success;
    } else if (status == 'submitted') {
      color = onHero ? const Color(0xFF7DD3FC) : p.info;
    } else if (status == 'rejected' || status == 'overdue') {
      color = onHero ? const Color(0xFFFCA5A5) : p.danger;
    }

    if (onHero) {
      final isPendingOnHero = status == 'pending';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isPendingOnHero
              ? AppColors.goldWarm
              : Colors.black.withOpacity(0.28),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPendingOnHero
                ? AppColors.goldWarm
                : color.withOpacity(0.75),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: isPendingOnHero ? const Color(0xFF102322) : color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: isPendingOnHero ? const Color(0xFF102322) : Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      );
    }

    return ProStatusPill(label: label, color: color, showDot: true);
  }

  // ===========================================================================
  // DIALOGS
  // ===========================================================================
  void _showIssueInvoiceDialog(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final students = StudentService.instance.allStudents;
    if (students.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(loc.translate('noStudentsEnrolledAlertTitle')),
          content: Text(loc.translate('addOneStudentBeforeTuitionMsg')),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(loc.understood),
            ),
          ],
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (_) => _IssueFeeDialog(
        students: students,
        hostMessenger: ScaffoldMessenger.of(context),
      ),
    );
  }

  void _showUploadReceiptDialog(BuildContext context, MonthlyPayment payment) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UploadReceiptDialog(
        payment: payment,
        hostMessenger: ScaffoldMessenger.of(context),
      ),
    );
  }

  void _showReceiptInspectorDialog(
      BuildContext context, MonthlyPayment payment) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final hasValidUrl = StorageService.isValidMediaRef(payment.receiptUrl);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(loc.translate('receiptInspectorTitle')),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasValidUrl) ...[
                GestureDetector(
                  onTap: () => _openFullScreenReceipt(payment.receiptUrl!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      children: [
                        Container(
                          constraints: const BoxConstraints(maxHeight: 240),
                          width: double.infinity,
                          color: p.surfaceSubtle,
                          child: ProSignedImage(
                            mediaRef: payment.receiptUrl!,
                            width: 560,
                            fit: BoxFit.cover,
                            placeholder: SizedBox(
                              height: 150,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: p.primary,
                                ),
                              ),
                            ),
                            errorWidget: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  Icon(Icons.broken_image_rounded,
                                      color: p.inkMuted, size: 32),
                                  const SizedBox(height: 6),
                                  Text(
                                    loc.translate('couldNotLoadReceiptImage'),
                                    style: TextStyle(
                                        fontSize: 12, color: p.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          bottom: 8,
                          end: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.65),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.zoom_in_rounded,
                                    size: 13, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  loc.translate('tapToZoomHint'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_rounded,
                        size: 28, color: p.primary),
                    const SizedBox(height: 6),
                    Text(
                      loc.translate('paymentSummaryHeader'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const Divider(height: 18),
                    _buildReceiptRow(
                        p, loc.translate('beneficiaryLabel'), loc.appName),
                    _buildReceiptRow(
                        p, loc.translate('payerNameLabel'), payment.parentName),
                    _buildReceiptRow(
                        p, loc.roleStudent, payment.studentName),
                    _buildReceiptRow(
                        p, loc.translate('monthShort'), payment.month),
                    _buildReceiptRow(p, loc.translate('amountShort'),
                        loc.formatCurrency(payment.amount, decimals: 2)),
                    _buildReceiptRow(p, loc.translate('statusFieldLabel'),
                        loc.localizedPaymentStatus(payment.status)),
                  ],
                ),
              ),
              if (payment.notes != null && payment.notes!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  loc.tr('parentNoteQuote', {'note': payment.notes!}),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                    color: p.inkSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (_isSuperAdmin && payment.isSubmitted) ...[
            TextButton(
              onPressed: () {
                final hostCtx = Navigator.of(context).context;
                Navigator.pop(ctx);
                _showRejectDialog(hostCtx, payment);
              },
              child: Text(
                loc.translate('rejectWithReasonAction'),
                style: TextStyle(color: p.danger),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await PaymentService.instance
                      .approvePayment(paymentId: payment.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(loc.tr('paymentApprovedForMsg', {
                          'name': payment.studentName,
                        })),
                        backgroundColor: p.success,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(SupabaseService.cleanErrorMessage(e)),
                        backgroundColor: p.danger,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: p.success,
                foregroundColor: Colors.white,
              ),
              child: Text(loc.approvePayment),
            ),
          ] else
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(loc.close),
            ),
        ],
      ),
    );
  }

  void _openFullScreenReceipt(String url) {
    final loc = AppLocalizations.of(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            leading: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              loc.translate('receiptImageTitle'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.6,
              maxScale: 4.0,
              child: ProSignedImage(
                mediaRef: url,
                fit: BoxFit.contain,
                placeholder: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorWidget: const Icon(Icons.broken_image_rounded,
                    color: Colors.white54, size: 42),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildReceiptRow(AppPalette p, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: p.inkSecondary)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context, MonthlyPayment payment) {
    showDialog<void>(
      context: context,
      builder: (_) => _RejectReceiptDialog(
        payment: payment,
        hostMessenger: ScaffoldMessenger.of(context),
      ),
    );
  }
}

class _IssueFeeDialog extends StatefulWidget {
  final List<Student> students;
  final ScaffoldMessengerState hostMessenger;

  const _IssueFeeDialog({
    required this.students,
    required this.hostMessenger,
  });

  @override
  State<_IssueFeeDialog> createState() => _IssueFeeDialogState();
}

class _IssueFeeDialogState extends State<_IssueFeeDialog> {
  late Student _selectedStudent;
  String _calendarType = 'gregorian'; // 'gregorian' | 'ethiopian'
  String _sponsorshipType = 'none'; // 'none' | 'partial' | 'full'
  DateTime _feeStartDate = DateTime.now();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 10));
  bool _includeRegFee = false;
  final _monthCtrl = TextEditingController();
  final _amountCtrl = TextEditingController(text: '500');
  final _sponsorCoverCtrl = TextEditingController(text: '250');
  final _regFeeCtrl = TextEditingController(text: '500');
  bool _isSaving = false;
  bool _didInitLocalizedDefaults = false;

  @override
  void initState() {
    super.initState();
    _selectedStudent = widget.students.first;
    _syncFromStudent(_selectedStudent);
  }

  void _syncFromStudent(Student s) {
    _sponsorshipType = s.sponsorshipType;
    _feeStartDate = s.enrollmentDate;
    final defaultDue = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      s.enrollmentDate.day.clamp(1, 28),
    );
    _dueDate = defaultDue.isBefore(DateTime.now())
        ? DateTime.now().add(const Duration(days: 5))
        : defaultDue;
    _amountCtrl.text = s.monthlyTuitionAmount.toStringAsFixed(0);
    _sponsorCoverCtrl.text = (s.sponsoredDiscountAmount > 0
            ? s.sponsoredDiscountAmount
            : (s.monthlyTuitionAmount / 2))
        .toStringAsFixed(0);
    _includeRegFee = !s.registrationFeePaid;
  }

  void _refreshMonthLabel(AppLocalizations loc) {
    _monthCtrl.text = _calendarType == 'ethiopian'
        ? EthiopianDateHelper.formatMonthYear(_feeStartDate, loc)
        : loc.formatMonthYear(_feeStartDate);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitLocalizedDefaults) {
      _didInitLocalizedDefaults = true;
      _refreshMonthLabel(AppLocalizations.of(context));
    }
  }

  @override
  void dispose() {
    _monthCtrl.dispose();
    _amountCtrl.dispose();
    _sponsorCoverCtrl.dispose();
    _regFeeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _feeStartDate : _dueDate;
    DateTime? picked;
    if (_calendarType == 'ethiopian') {
      picked = await EthiopianDateHelper.showEthiopianDatePickerDialog(
        context,
        initialDate: initial,
      );
    } else {
      picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
      );
    }
    if (!mounted || picked == null) return;
    setState(() {
      if (isStart) {
        _feeStartDate = picked!;
        if (_dueDate.isBefore(_feeStartDate)) {
          _dueDate = _feeStartDate.add(const Duration(days: 5));
        }
        _refreshMonthLabel(AppLocalizations.of(context));
      } else {
        _dueDate = picked!;
      }
    });
  }

  Future<void> _submit() async {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final baseAmt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final sponsorAmt = _sponsorshipType == 'partial'
        ? (double.tryParse(_sponsorCoverCtrl.text.trim()) ?? 0.0)
        : (_sponsorshipType == 'full' ? baseAmt : 0.0);

    if (_sponsorshipType == 'full') {
      setState(() => _isSaving = true);
      try {
        await PaymentService.instance.updateStudentSponsorship(
          student: _selectedStudent,
          sponsorshipType: 'full',
          monthlyTuitionAmount: baseAmt > 0 ? baseAmt : 500.0,
          enrollmentDate: _feeStartDate,
        );
        if (!mounted) return;
        Navigator.pop(context);
        widget.hostMessenger.showSnackBar(
          SnackBar(
            content: Text(loc.tr('studentMarkedSponsoredMsg', {
              'name': _selectedStudent.fullName,
            })),
            backgroundColor: p.success,
          ),
        );
      } catch (e) {
        if (mounted) setState(() => _isSaving = false);
        widget.hostMessenger.showSnackBar(
          SnackBar(
            content: Text(SupabaseService.cleanErrorMessage(e)),
            backgroundColor: p.danger,
          ),
        );
      }
      return;
    }

    final month = _monthCtrl.text.trim();
    if (month.isEmpty) {
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(loc.translate('enterTuitionMonthError')),
          backgroundColor: p.danger,
        ),
      );
      return;
    }
    if (baseAmt <= 0) {
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(loc.translate('enterValidTuitionAmountError')),
          backgroundColor: p.danger,
        ),
      );
      return;
    }
    if (_sponsorshipType == 'partial' &&
        (sponsorAmt <= 0 || sponsorAmt >= baseAmt)) {
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(loc.translate('invalidPartialSponsorError')),
          backgroundColor: p.danger,
        ),
      );
      return;
    }
    final regFee = _includeRegFee
        ? (double.tryParse(_regFeeCtrl.text.trim()) ?? 0.0)
        : 0.0;
    if (_includeRegFee && regFee <= 0) {
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(loc.translate('enterValidTuitionAmountError')),
          backgroundColor: p.danger,
        ),
      );
      return;
    }

    final netTuition = (baseAmt - sponsorAmt).clamp(0.0, double.infinity);
    final totalPayable = netTuition + regFee;
    final feeType = _includeRegFee ? 'monthly_with_registration' : 'monthly';
    final ethLabel = _calendarType == 'ethiopian' ? month : null;
    final storedMonth = _calendarType == 'ethiopian'
        ? loc.formatMonthYear(_feeStartDate)
        : month;

    setState(() => _isSaving = true);
    try {
      await PaymentService.instance.createPaymentInvoice(
        studentId: _selectedStudent.id,
        studentName: _selectedStudent.fullName,
        parentId: _selectedStudent.parentId ?? '',
        parentName: _selectedStudent.parentName,
        parentEmail: _selectedStudent.parentEmail ?? '',
        month: storedMonth,
        amount: totalPayable,
        dueDate: _dueDate,
        feeStartDate: _feeStartDate,
        calendarType: _calendarType,
        ethiopianMonthLabel: ethLabel,
        sponsorshipType: _sponsorshipType,
        baseAmount: baseAmt,
        sponsorshipAmount: sponsorAmt,
        registrationFee: regFee,
        feeType: feeType,
        studentEnrollmentDate: _feeStartDate,
        syncStudentBilling: true,
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(loc.tr('tuitionIssuedForMsg', {
            'name': _selectedStudent.fullName,
          })),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _isSaving = false);
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(SupabaseService.cleanErrorMessage(e)),
          backgroundColor: p.danger,
        ),
      );
    }
  }

  String _formatDateChoice(DateTime dt, AppLocalizations loc) {
    if (_calendarType == 'ethiopian') {
      return EthiopianDateHelper.format(dt, loc);
    }
    return dt.toLocal().toString().substring(0, 10);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final baseAmt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final sponsorAmt = _sponsorshipType == 'partial'
        ? (double.tryParse(_sponsorCoverCtrl.text.trim()) ?? 0.0)
        : 0.0;
    final regFee = _includeRegFee
        ? (double.tryParse(_regFeeCtrl.text.trim()) ?? 0.0)
        : 0.0;
    final netTotal =
        (baseAmt - sponsorAmt).clamp(0.0, double.infinity) + regFee;

    return AlertDialog(
      title: Text(loc.issueFee),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Calendar switcher (Gregorian / Ethiopian)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  for (final cal in ['gregorian', 'ethiopian'])
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _calendarType = cal;
                            _refreshMonthLabel(loc);
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _calendarType == cal
                                ? p.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            cal == 'ethiopian'
                                ? loc.translate('ethiopianCalendarLabel')
                                : loc.translate('gregorianCalendarLabel'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _calendarType == cal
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
            DropdownButtonFormField<Student>(
              value: _selectedStudent,
              isExpanded: true,
              items: widget.students
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(
                          '${SurahNames.toTitleCase(s.fullName)} (${s.parentName})',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedStudent = val;
                    _syncFromStudent(val);
                    _refreshMonthLabel(loc);
                  });
                }
              },
              decoration: InputDecoration(labelText: loc.studentsCount),
            ),
            const SizedBox(height: 12),
            Text(
              loc.translate('sponsorshipTierLabel'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: p.inkSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tier in [
                  ('none', loc.translate('regularTuitionLabel')),
                  ('partial', loc.translate('partialSponsorshipLabel')),
                  ('full', loc.translate('fullSponsorshipLabel')),
                ])
                  ChoiceChip(
                    label: Text(tier.$2, style: const TextStyle(fontSize: 11.5)),
                    selected: _sponsorshipType == tier.$1,
                    onSelected: (_) =>
                        setState(() => _sponsorshipType = tier.$1),
                  ),
              ],
            ),
            if (_sponsorshipType == 'full') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.gold.withOpacity(0.4)),
                ),
                child: Text(
                  loc.translate('fullSponsorshipExplain'),
                  style: TextStyle(
                    fontSize: 12,
                    color: p.ink,
                    height: 1.4,
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              TextField(
                controller: _monthCtrl,
                decoration: InputDecoration(
                  labelText: loc.feeMonth,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText:
                      '${loc.feeAmount} (${loc.translate('currencyCode')})',
                ),
              ),
              if (_sponsorshipType == 'partial') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _sponsorCoverCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText:
                        '${loc.translate('sponsoredCoverageLabel')} (${loc.translate('currencyCode')})',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _includeRegFee,
                onChanged: (v) => setState(() => _includeRegFee = v ?? false),
                title: Text(
                  loc.translate('includeRegistrationFeeLabel'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
              if (_includeRegFee) ...[
                TextField(
                  controller: _regFeeCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText:
                        '${loc.translate('registrationFeeAmountLabel')} (${loc.translate('currencyCode')})',
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(isStart: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.feeStartDate,
                              style: TextStyle(
                                  fontSize: 10.5, color: p.inkSecondary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatDateChoice(_feeStartDate, loc),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(isStart: false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.translate('dueDateShortLabel'),
                              style: TextStyle(
                                  fontSize: 10.5, color: p.inkSecondary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatDateChoice(_dueDate, loc),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      loc.translate('parentPaysNetLabel'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.primary,
                      ),
                    ),
                    Text(
                      loc.formatCurrency(netTotal),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: p.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  _sponsorshipType == 'full'
                      ? loc.translate('saveSponsorshipAction')
                      : loc.issueFee,
                ),
        ),
      ],
    );
  }
}

class _UploadReceiptDialog extends StatefulWidget {
  final MonthlyPayment payment;
  final ScaffoldMessengerState hostMessenger;

  const _UploadReceiptDialog({
    required this.payment,
    required this.hostMessenger,
  });

  @override
  State<_UploadReceiptDialog> createState() => _UploadReceiptDialogState();
}

class _UploadReceiptDialogState extends State<_UploadReceiptDialog> {
  String _selectedMethod = 'Commercial Bank of Ethiopia (CBE)';
  final _noteCtrl = TextEditingController();
  XFile? _selectedReceipt;
  bool _isUploading = false;
  bool _didInitLocalizedDefaults = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitLocalizedDefaults) {
      _didInitLocalizedDefaults = true;
      _noteCtrl.text =
          AppLocalizations.of(context).translate('defaultReceiptNote');
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final receipt = _selectedReceipt;
    if (receipt == null) return;
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    setState(() => _isUploading = true);
    try {
      final bytes = await receipt.readAsBytes();
      final syncedOnline =
          await PaymentService.instance.submitPaymentReceiptOfflineAware(
        paymentId: widget.payment.id,
        receiptBytes: bytes,
        fileName: receipt.name,
        customNote: '$_selectedMethod — ${_noteCtrl.text.trim()}',
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(
            syncedOnline
                ? loc.translate('receiptSubmittedSuccessMsg')
                : loc.savedOfflineQueued,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
      }
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(SupabaseService.cleanErrorMessage(e)),
          backgroundColor: p.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final receipt = _selectedReceipt;

    return AlertDialog(
      title: Text(loc.translate('uploadPaymentReceiptTitle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.tr('studentMonthLine', {
                'name': widget.payment.studentName,
                'month': widget.payment.month,
              }),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            Text(
              loc.tr('amountDueLine', {
                'amount': widget.payment.amount.toStringAsFixed(0),
              }),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.primary,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _selectedMethod,
              isExpanded: true,
              items: [
                DropdownMenuItem(
                  value: 'Commercial Bank of Ethiopia (CBE)',
                  child: Text(loc.translate('cbeMobileBanking')),
                ),
                DropdownMenuItem(
                  value: 'Telebirr',
                  child: Text(loc.translate('telebirrMobile')),
                ),
                DropdownMenuItem(
                  value: 'Cash Deposit',
                  child: Text(loc.translate('cashSlipLabel')),
                ),
              ],
              onChanged: _isUploading
                  ? null
                  : (val) {
                      if (val != null) {
                        setState(() => _selectedMethod = val);
                      }
                    },
              decoration:
                  InputDecoration(labelText: loc.translate('paymentChannelLabel')),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _isUploading
                  ? null
                  : () async {
                      final picked = await ImagePicker().pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1400,
                        maxHeight: 1400,
                        imageQuality: 78,
                      );
                      if (mounted && picked != null) {
                        setState(() => _selectedReceipt = picked);
                      }
                    },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.primary.withOpacity(0.35)),
                ),
                child: Column(
                  children: [
                    Icon(
                      receipt != null
                          ? Icons.check_circle_outline_rounded
                          : Icons.add_photo_alternate_rounded,
                      size: 32,
                      color: p.primary,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      receipt != null
                          ? loc.tr('selectedFileLabel', {'name': receipt.name})
                          : loc.translate('tapPickReceiptHint'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      receipt != null
                          ? loc.translate('tapToChangeImage')
                          : loc.translate('chooseSlipFromGallery'),
                      style: TextStyle(fontSize: 11, color: p.inkMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              enabled: !_isUploading,
              decoration: InputDecoration(
                labelText: loc.translate('transactionRefLabel'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isUploading ? null : () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: (_isUploading || receipt == null) ? null : _submit,
          child: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(loc.translate('submitReceiptAction')),
        ),
      ],
    );
  }
}

class _RejectReceiptDialog extends StatefulWidget {
  final MonthlyPayment payment;
  final ScaffoldMessengerState hostMessenger;

  const _RejectReceiptDialog({
    required this.payment,
    required this.hostMessenger,
  });

  @override
  State<_RejectReceiptDialog> createState() => _RejectReceiptDialogState();
}

class _RejectReceiptDialogState extends State<_RejectReceiptDialog> {
  final _reasonCtrl = TextEditingController();
  bool _isSaving = false;
  bool _didInitLocalizedDefaults = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitLocalizedDefaults) {
      _didInitLocalizedDefaults = true;
      _reasonCtrl.text =
          AppLocalizations.of(context).translate('defaultRejectReceiptReason');
    }
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) return;
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    setState(() => _isSaving = true);
    try {
      await PaymentService.instance.rejectPayment(
        paymentId: widget.payment.id,
        reason: reason,
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(
            loc.tr('paymentRejectedSentMsg', {
              'name': widget.payment.parentName,
            }),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
      }
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(SupabaseService.cleanErrorMessage(e)),
          backgroundColor: p.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(loc.translate('rejectPaymentReceiptTitle')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.tr('specifyRejectionReasonMsg', {
              'name': widget.payment.parentName,
            }),
            style: const TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: loc.translate('rejectionReasonRequiredLabel'),
              hintText: loc.translate('rejectionReasonHint'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: p.danger,
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(loc.translate('confirmRejectionAction')),
        ),
      ],
    );
  }
}

class _EditableBankEntry {
  final String id;
  final String originalLabelKey;
  final String originalTranslatedLabel;
  final String accountName;
  final TextEditingController nameCtrl;
  final TextEditingController numberCtrl;

  _EditableBankEntry({
    required this.id,
    required this.originalLabelKey,
    required this.originalTranslatedLabel,
    required this.accountName,
    required String initialName,
    required String initialNumber,
  })  : nameCtrl = TextEditingController(text: initialName),
        numberCtrl = TextEditingController(text: initialNumber);

  void dispose() {
    nameCtrl.dispose();
    numberCtrl.dispose();
  }
}

class _EditPaymentChannelsDialog extends StatefulWidget {
  final List<CenterPaymentChannel> channels;
  final ScaffoldMessengerState hostMessenger;

  const _EditPaymentChannelsDialog({
    required this.channels,
    required this.hostMessenger,
  });

  @override
  State<_EditPaymentChannelsDialog> createState() =>
      _EditPaymentChannelsDialogState();
}

class _EditPaymentChannelsDialogState
    extends State<_EditPaymentChannelsDialog> {
  final List<_EditableBankEntry> _entries = [];
  bool _initialized = false;
  bool _isSaving = false;
  String? _error;
  int _nextId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final loc = AppLocalizations.of(context);
    for (final ch in widget.channels) {
      final translated = loc.translate(ch.labelKey);
      _entries.add(
        _EditableBankEntry(
          id: ch.id,
          originalLabelKey: ch.labelKey,
          originalTranslatedLabel: translated,
          accountName: ch.accountName,
          initialName: translated,
          initialNumber: ch.accountNumber.trim(),
        ),
      );
    }
    if (_entries.isEmpty) {
      _entries.add(
        _EditableBankEntry(
          id: 'bank_${DateTime.now().millisecondsSinceEpoch}_${_nextId++}',
          originalLabelKey: '',
          originalTranslatedLabel: '',
          accountName: 'Kheyrukum Islamic Center',
          initialName: '',
          initialNumber: '',
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _addBankEntry() {
    setState(() {
      _error = null;
      _entries.add(
        _EditableBankEntry(
          id: 'bank_${DateTime.now().millisecondsSinceEpoch}_${_nextId++}',
          originalLabelKey: '',
          originalTranslatedLabel: '',
          accountName: 'Kheyrukum Islamic Center',
          initialName: '',
          initialNumber: '',
        ),
      );
    });
  }

  void _removeBankEntry(int index) {
    if (_entries.length <= 1) return;
    final removed = _entries[index];
    setState(() {
      _error = null;
      _entries.removeAt(index);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final loc = AppLocalizations.of(context);
    final updatedChannels = <CenterPaymentChannel>[];

    for (var i = 0; i < _entries.length; i++) {
      final entry = _entries[i];
      final name = entry.nameCtrl.text.trim();
      final number = entry.numberCtrl.text.trim();
      if (name.isEmpty && number.isEmpty) continue;
      if (name.isEmpty || number.isEmpty) {
        setState(() => _error = loc.translate('atLeastOneBankRequiredMsg'));
        return;
      }
      final resolvedLabelKey = (entry.originalLabelKey.isNotEmpty &&
              name == entry.originalTranslatedLabel)
          ? entry.originalLabelKey
          : name;
      updatedChannels.add(
        CenterPaymentChannel(
          id: entry.id,
          labelKey: resolvedLabelKey,
          accountName: entry.accountName,
          accountNumber: number,
          displayOrder: updatedChannels.length + 1,
        ),
      );
    }

    if (updatedChannels.isEmpty) {
      setState(() => _error = loc.translate('atLeastOneBankRequiredMsg'));
      return;
    }

    final p = AppColors.of(context);
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await PaymentService.instance.savePaymentChannelList(updatedChannels);
      if (!mounted) return;
      Navigator.pop(context);
      widget.hostMessenger.showSnackBar(
        SnackBar(
          content: Text(loc.translate('paymentChannelsSavedMsg')),
          backgroundColor: p.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = SupabaseService.cleanErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    return Dialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: p.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: p.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.account_balance_rounded,
                        color: p.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      loc.translate('editPaymentChannelsTitle'),
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded,
                        size: 20, color: p.inkSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < _entries.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        Container(
                          key: ValueKey('bank_${_entries[i].id}'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _entries[i].nameCtrl,
                                      enabled: !_isSaving,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.ink,
                                      ),
                                      decoration: InputDecoration(
                                        labelText:
                                            loc.translate('bankNameLabel'),
                                        hintText: loc.translate('bankNameHint'),
                                        prefixIcon: const Icon(
                                            Icons.account_balance_rounded,
                                            size: 17),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  if (_entries.length > 1) ...[
                                    const SizedBox(width: 4),
                                    IconButton(
                                      onPressed: _isSaving
                                          ? null
                                          : () => _removeBankEntry(i),
                                      tooltip:
                                          loc.translate('removeBankTooltip'),
                                      icon: Icon(Icons.delete_outline_rounded,
                                          size: 20, color: p.danger),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _entries[i].numberCtrl,
                                enabled: !_isSaving,
                                keyboardType: TextInputType.text,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                                decoration: InputDecoration(
                                  labelText:
                                      loc.translate('accountNumberLabel'),
                                  hintText:
                                      loc.translate('accountNumberHint'),
                                  prefixIcon:
                                      const Icon(Icons.tag_rounded, size: 17),
                                  isDense: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isSaving ? null : _addBankEntry,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(loc.translate('addBankAccountAction')),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.primary,
                            side: BorderSide(
                                color: p.primary.withOpacity(0.45)),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    color: p.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.pop(context),
                      child: Text(loc.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.primary,
                        foregroundColor: p.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isSaving
                            ? loc.savingProgress
                            : loc.translate('saveAccountsAction'),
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
  }
}

class _CopyAccountButton extends StatefulWidget {
  final String accountNumber;
  final String label;
  final String copyLabel;
  final String copiedLabel;
  final String copiedSnackText;
  final AppPalette p;

  const _CopyAccountButton({
    required this.accountNumber,
    required this.label,
    required this.copyLabel,
    required this.copiedLabel,
    required this.copiedSnackText,
    required this.p,
  });

  @override
  State<_CopyAccountButton> createState() => _CopyAccountButtonState();
}

class _CopyAccountButtonState extends State<_CopyAccountButton> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _handleCopy() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: widget.accountNumber));
    _resetTimer?.cancel();
    setState(() => _copied = true);
    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text(widget.copiedSnackText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _copied ? widget.p.success : widget.p.primary;
    final bgColor =
        _copied ? widget.p.success.withOpacity(0.14) : widget.p.primarySoft;

    return InkWell(
      onTap: _handleCopy,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 14,
              color: activeColor,
            ),
            const SizedBox(width: 5),
            Text(
              _copied ? widget.copiedLabel : widget.copyLabel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: activeColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
