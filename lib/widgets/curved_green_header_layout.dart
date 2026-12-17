import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_colors.dart';
import 'islamic_pattern_painter.dart';
import 'pro_ui_kit.dart';

/// Vertical spacing profile for [CurvedGreenHeaderLayout].
enum CurvedHeaderMode {
  hero,
  standard,
  profile,
  compact,
}

/// Unicode Bidirectional (BiDi) isolation helpers so mixed Arabic/English/Amharic
/// contact names and snippets never collide or reorder punctuation awkwardly.
class BidiTextHelper {
  BidiTextHelper._();

  static const String _fsi = '\u2068';
  static const String _pdi = '\u2069';

  /// Wraps a non-empty string in Unicode First Strong Isolate (FSI ... PDI) marks.
  static String isolate(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;
    if (trimmed.startsWith(_fsi) && trimmed.endsWith(_pdi)) return trimmed;
    return '$_fsi$trimmed$_pdi';
  }

  /// Isolates each side of a composite `"Name A & Name B"` DM title independently
  /// so mixed Arabic/English names stay visually balanced in both RTL and LTR.
  static String isolateCompositeTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return title;
    if (trimmed.contains(' & ')) {
      final parts = trimmed.split(' & ');
      return parts
          .where((part) => part.trim().isNotEmpty)
          .map(isolate)
          .join(' & ');
    }
    return isolate(trimmed);
  }
}

/// Metric entry rendered inside [EmeraldHeaderStatBar].
class EmeraldHeaderStat {
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;

  const EmeraldHeaderStat({
    required this.label,
    required this.value,
    this.valueColor,
    this.onTap,
  });
}

/// Unified full-bleed Deep Pine / Emerald geometric curved header scaffold body.
/// Matches the Login screen signature aesthetic while giving working screens
/// proportional header height, light status bar icons, curved cream transition,
/// and proper floating bottom-nav scroll clearance.
class CurvedGreenHeaderLayout extends StatelessWidget {
  final CurvedHeaderMode mode;
  final Widget headerContent;
  final List<Widget>? bodySlivers;
  final List<Widget>? bodyChildren;
  final Future<void> Function()? onRefresh;
  final bool hasBottomNav;
  final double curveRadius;
  final EdgeInsetsGeometry? bodyPadding;
  final Widget? floatingActionButton;
  final EdgeInsetsGeometry? headerPadding;

  const CurvedGreenHeaderLayout({
    super.key,
    this.mode = CurvedHeaderMode.standard,
    required this.headerContent,
    this.bodySlivers,
    this.bodyChildren,
    this.onRefresh,
    this.hasBottomNav = true,
    this.curveRadius = 30.0,
    this.bodyPadding,
    this.floatingActionButton,
    this.headerPadding,
  }) : assert(
          bodySlivers != null || bodyChildren != null,
          'Provide either bodySlivers or bodyChildren',
        );

  /// Bottom clearance required for content to scroll cleanly above the floating nav pill.
  static double bottomNavClearance(
    BuildContext context, {
    bool hasBottomNav = true,
  }) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return hasBottomNav ? (96.0 + 24.0 + safeBottom) : (28.0 + safeBottom);
  }

  /// Crisp light status bar icons for every screen featuring the dark emerald header.
  static SystemUiOverlayStyle lightStatusBarStyle(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );
  }

  /// Brand emerald header gradient tuned for both Warm Sanctuary (light) and Emerald Night (dark).
  static LinearGradient headerGradient(AppPalette p) {
    if (p.isDark) return p.heroGradient;
    return const LinearGradient(
      colors: [AppColors.pineRich, AppColors.pinePrimary, AppColors.pineDeep],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  EdgeInsetsGeometry _defaultHeaderPadding() {
    switch (mode) {
      case CurvedHeaderMode.compact:
        return const EdgeInsets.fromLTRB(20, 4, 20, 18);
      case CurvedHeaderMode.profile:
        return const EdgeInsets.fromLTRB(20, 4, 20, 20);
      case CurvedHeaderMode.standard:
        return const EdgeInsets.fromLTRB(20, 4, 20, 22);
      case CurvedHeaderMode.hero:
        return const EdgeInsets.fromLTRB(20, 8, 20, 28);
    }
  }

  double _topSpacerOffset() {
    switch (mode) {
      case CurvedHeaderMode.compact:
        return 8.0;
      case CurvedHeaderMode.profile:
        return 10.0;
      case CurvedHeaderMode.standard:
        return 10.0;
      case CurvedHeaderMode.hero:
        return 14.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final gradient = headerGradient(p);
    final resolvedHeaderPadding = headerPadding ?? _defaultHeaderPadding();

    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: gradient),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: IslamicGeometricPattern(
                  color: Colors.white,
                  opacity: 0.06,
                  cellSize: 48,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: topInset + _topSpacerOffset()),
                Padding(
                  padding: resolvedHeaderPadding,
                  child: headerContent,
                ),
                Container(
                  height: 22,
                  decoration: BoxDecoration(
                    color: p.canvas,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(curveRadius),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      DecoratedSliver(
        decoration: BoxDecoration(color: p.canvas),
        sliver: SliverMainAxisGroup(
          slivers: [
            if (bodySlivers != null)
              ...bodySlivers!
            else
              SliverPadding(
                padding: bodyPadding ??
                    EdgeInsets.fromLTRB(
                      20,
                      4,
                      20,
                      bottomNavClearance(context, hasBottomNav: hasBottomNav),
                    ),
                sliver: SliverList.list(children: bodyChildren!),
              ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: ColoredBox(color: p.canvas),
            ),
          ],
        ),
      ),
    ];

    Widget scrollView = CustomScrollView(
      physics: onRefresh != null
          ? const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            )
          : const BouncingScrollPhysics(),
      slivers: slivers,
    );

    if (onRefresh != null) {
      scrollView = RefreshIndicator(
        color: p.primary,
        backgroundColor: p.surface,
        edgeOffset: topInset + 8,
        onRefresh: onRefresh!,
        child: scrollView,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBarStyle(context),
      child: ColoredBox(
        color: p.canvas,
        child: Stack(
          children: [
            // Top emerald backdrop prevents any light/cream flash on pull-down overscroll
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset + 200,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: gradient),
              ),
            ),
            Positioned.fill(child: scrollView),
            if (floatingActionButton != null)
              PositionedDirectional(
                end: 20,
                bottom: (hasBottomNav ? 94.0 : 20.0) + bottomInset,
                child: floatingActionButton!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Frosted 40x40 glass action button designed for dark emerald headers.
class EmeraldHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const EmeraldHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Shared Notification Bell + unread badge + Settings action pair for dashboard headers.
class DashboardHeaderActions extends StatelessWidget {
  final ValueListenable<int> unreadCountNotifier;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;
  final String notificationsTooltip;
  final String settingsTooltip;

  const DashboardHeaderActions({
    super.key,
    required this.unreadCountNotifier,
    required this.onOpenNotifications,
    required this.onOpenSettings,
    this.notificationsTooltip = 'Notifications',
    this.settingsTooltip = 'Settings',
  });

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<int>(
          valueListenable: unreadCountNotifier,
          builder: (context, totalUnread, _) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                EmeraldHeaderIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: notificationsTooltip,
                  onTap: onOpenNotifications,
                ),
                if (totalUnread > 0)
                  PositionedDirectional(
                    top: -4,
                    end: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      decoration: BoxDecoration(
                        color: p.danger,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.pineDeep,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          totalUnread > 9 ? '9+' : '$totalUnread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(width: 8),
        EmeraldHeaderIconButton(
          icon: Icons.settings_outlined,
          tooltip: settingsTooltip,
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}

/// Translucent dark glass 3-column metrics strip rendered inside emerald headers.
class EmeraldHeaderStatBar extends StatelessWidget {
  final List<EmeraldHeaderStat> items;

  const EmeraldHeaderStatBar({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 30,
                color: Colors.white.withValues(alpha: 0.18),
              ),
            Expanded(
              child: InkWell(
                onTap: items[i].onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        items[i].value,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: items[i].valueColor ?? Colors.white,
                          letterSpacing: -0.5,
                          height: 1.05,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        items[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.82),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Vertical icon-above-text quick action card designed to prevent truncation in 2-column grids.
class EmeraldStackedActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;
  final bool isLoading;

  const EmeraldStackedActionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accent,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    return ProCard(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: isLoading
                ? Center(
                    child: SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    ),
                  )
                : Icon(icon, size: 19, color: accent),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: p.ink,
              letterSpacing: -0.1,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: p.inkSecondary,
              height: 1.28,
            ),
          ),
        ],
      ),
    );
  }
}
