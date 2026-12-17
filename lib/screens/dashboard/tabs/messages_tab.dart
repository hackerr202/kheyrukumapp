import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/models/chat_message.dart';
import '../../../core/services/auth_session_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/halaqah_service.dart';
import '../../../core/services/messaging_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/curved_green_header_layout.dart';
import '../../../widgets/pro_shimmer.dart';
import '../../../widgets/pro_ui_kit.dart';
import '../../messages/chat_screen.dart';

/// Flagship Messages Hub:
/// - Lazy CustomScrollView + SliverList rendering with shimmer loading, retryable error & empty states
/// - Real-time conversation list with role-aware display titles, group deduplication & unread counts
/// - Role-scoped New Chat contact picker triggered from the top bar `+ New` pill
class MessagesTab extends StatefulWidget {
  final ValueNotifier<int>? newChatTrigger;
  final Widget? headerActions;

  const MessagesTab({
    super.key,
    this.newChatTrigger,
    this.headerActions,
  });

  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    widget.newChatTrigger?.addListener(_onExternalNewChatTrigger);
    if (MessagingService.instance.allConversations.isEmpty) {
      MessagingService.instance.refreshAndSubscribe();
    }
  }

  @override
  void didUpdateWidget(covariant MessagesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.newChatTrigger != widget.newChatTrigger) {
      oldWidget.newChatTrigger?.removeListener(_onExternalNewChatTrigger);
      widget.newChatTrigger?.addListener(_onExternalNewChatTrigger);
    }
  }

  @override
  void dispose() {
    widget.newChatTrigger?.removeListener(_onExternalNewChatTrigger);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onExternalNewChatTrigger() {
    if (!mounted) return;
    if (AuthSessionService.instance.isAdmin) {
      _showAdminActionSheet(context);
    } else {
      _openNewChatSheet(context);
    }
  }

  List<Conversation> _deduplicateConversations(List<Conversation> convos) {
    final seen = <String, Conversation>{};
    for (final c in convos) {
      final isCircleOrBroadcast = c.isGroup ||
          c.groupType == 'parent_group' ||
          c.groupType == 'broadcast';
      final key = isCircleOrBroadcast
          ? 'group::${c.groupType}::${(c.halaqahId != null && c.halaqahId!.isNotEmpty) ? c.halaqahId! : c.title.trim().toLowerCase()}'
          : 'direct::${c.id}';
      final existing = seen[key];
      if (existing == null ||
          c.lastMessageTime.isAfter(existing.lastMessageTime)) {
        seen[key] = c;
      }
    }
    return seen.values.toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return b.lastMessageTime.compareTo(a.lastMessageTime);
      });
  }

  Future<void> _handleRefresh() async {
    await MessagingService.instance.refreshAndSubscribe();
  }

  void _openConversation(BuildContext context, Conversation convo) {
    MessagingService.instance.markConversationRead(convo.id);
    final currentUserId = AuthSessionService.instance.userId;
    final currentRole = AuthSessionService.instance.currentRole;
    final displayTitle =
        MessagingService.instance.displayTitleFor(convo, currentUserId);

    final String resolvedTargetRole;
    if (convo.groupType == 'direct_teacher') {
      resolvedTargetRole = currentRole == 'parent' ? 'teacher' : 'parent';
    } else if (convo.groupType == 'direct_admin') {
      resolvedTargetRole =
          (currentRole == 'parent' || currentRole == 'teacher')
              ? 'admin'
              : 'parent';
    } else {
      resolvedTargetRole = convo.groupType;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: convo.id,
          conversationTitle: displayTitle,
          targetRole: resolvedTargetRole,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final messaging = MessagingService.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([
        AuthSessionService.instance.roleNotifier,
        messaging.isLoadingNotifier,
        messaging.errorNotifier,
      ]),
      builder: (context, _) {
        final currentRole = AuthSessionService.instance.currentRole;
        final isAdmin = currentRole == 'admin' || currentRole == 'superadmin';
        final isTeacher = currentRole == 'teacher';
        final isParent = currentRole == 'parent';
        final currentUserId = AuthSessionService.instance.userId;
        final isLoading = messaging.isLoadingNotifier.value;
        final errorMsg = messaging.errorNotifier.value;

        return StreamBuilder<List<Conversation>>(
          stream: messaging.conversationsStream,
          initialData: messaging.allConversations,
          builder: (context, _) {
            final allConvos = _deduplicateConversations(
              messaging.getConversationsForUser(
                currentUserId,
                role: currentRole,
              ),
            );

            final filteredConvos = _searchQuery.isEmpty
                ? allConvos
                : allConvos.where((c) {
                    final query = _searchQuery.toLowerCase();
                    final displayTitle =
                        messaging.displayTitleFor(c, currentUserId);
                    return displayTitle.toLowerCase().contains(query) ||
                        c.title.toLowerCase().contains(query) ||
                        c.lastMessage.toLowerCase().contains(query);
                  }).toList();

            final baseClearance =
                CurvedGreenHeaderLayout.bottomNavClearance(context);
            final listBottomPad =
                baseClearance + (!isParent ? 68.0 : 0.0);

            return CurvedGreenHeaderLayout(
              mode: CurvedHeaderMode.compact,
              onRefresh: _handleRefresh,
              floatingActionButton: !isParent
                  ? FloatingActionButton.extended(
                      heroTag: 'messages_new_chat_fab',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _onExternalNewChatTrigger();
                      },
                      backgroundColor: p.primary,
                      foregroundColor: p.onPrimary,
                      elevation: 4,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(
                        loc.translate('newShortButton'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : null,
              headerContent: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          loc.navMessages,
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
                      if (widget.headerActions != null) widget.headerActions!,
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isTeacher
                        ? loc.messagesSubtitleTeacher
                        : (isParent
                            ? loc.messagesSubtitleParent
                            : loc.messagesSubtitleAdmin),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.80),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  ProSearchField(
                    controller: _searchCtrl,
                    hintText: isParent
                        ? loc.translate('searchParentChatsHint')
                        : loc.searchChatsHint,
                    query: _searchQuery,
                    onDarkHeader: true,
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim()),
                  ),
                ],
              ),
              bodySlivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isParent) ...[
                          Row(
                            children: [
                              Expanded(
                                child: _buildQuickActionButton(
                                  p: p,
                                  icon: Icons.menu_book_rounded,
                                  label: loc.ustazDirect,
                                  color: p.primary,
                                  onTap: () => _startParentDirectChat(
                                    context,
                                    role: 'teacher',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildQuickActionButton(
                                  p: p,
                                  icon: Icons.admin_panel_settings_outlined,
                                  label: loc.directorDirect,
                                  color: p.gold,
                                  onTap: () => _startParentDirectChat(
                                    context,
                                    role: 'admin',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else if (isTeacher) ...[
                          Row(
                            children: [
                              Expanded(
                                child: _buildQuickActionButton(
                                  p: p,
                                  icon: Icons.chat_bubble_outline_rounded,
                                  label: loc.classParents,
                                  color: p.primary,
                                  onTap: () =>
                                      _showTeacherMessageParentSheet(context),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildQuickActionButton(
                                  p: p,
                                  icon: Icons.people_outline_rounded,
                                  label: loc.allContacts,
                                  color: p.gold,
                                  onTap: () => _openNewChatSheet(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (errorMsg != null && filteredConvos.isNotEmpty) ...[
                          if (isParent || isTeacher) const SizedBox(height: 12),
                          _buildSyncErrorBanner(p, loc, errorMsg),
                        ],
                      ],
                    ),
                  ),
                ),
                if (isLoading && allConvos.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, listBottomPad),
                    sliver: const SliverToBoxAdapter(
                      child: ProChatListSkeleton(),
                    ),
                  )
                else if (errorMsg != null && allConvos.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, listBottomPad),
                    sliver: SliverToBoxAdapter(
                      child: ProEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: loc.couldNotLoadMessages,
                        message: errorMsg,
                        actionLabel: loc.retry,
                        onAction: _handleRefresh,
                      ),
                    ),
                  )
                else if (filteredConvos.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, listBottomPad),
                    sliver: SliverToBoxAdapter(
                      child: ProEmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: _searchQuery.isNotEmpty
                            ? loc.noChatsMatching
                            : loc.noConversationsYet,
                        message: _searchQuery.isNotEmpty
                            ? loc.searchChatsHint
                            : (isParent
                                ? loc.translate('parentMessagesEmptyDesc')
                                : (isTeacher
                                    ? loc.messagesSubtitleTeacher
                                    : loc.messagesSubtitleAdmin)),
                        actionLabel: _searchQuery.isNotEmpty
                            ? loc.clearSearch
                            : (isParent
                                ? null
                                : loc.translate('startNewChatAction')),
                        onAction: _searchQuery.isNotEmpty
                            ? () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              }
                            : (isParent
                                ? null
                                : () {
                                    if (isAdmin) {
                                      _showAdminActionSheet(context);
                                    } else {
                                      _openNewChatSheet(context);
                                    }
                                  }),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, listBottomPad),
                    sliver: SliverList.builder(
                      itemCount: filteredConvos.length,
                      itemBuilder: (context, index) {
                        final convo = filteredConvos[index];
                        final isFirst = index == 0;
                        final isLast = index == filteredConvos.length - 1;
                        return Container(
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.vertical(
                              top: isFirst
                                  ? const Radius.circular(20)
                                  : Radius.zero,
                              bottom: isLast
                                  ? const Radius.circular(20)
                                  : Radius.zero,
                            ),
                            border: Border(
                              top: isFirst
                                  ? BorderSide(color: p.border, width: 1)
                                  : BorderSide.none,
                              left: BorderSide(color: p.border, width: 1),
                              right: BorderSide(color: p.border, width: 1),
                              bottom: BorderSide(
                                color: isLast
                                    ? p.border
                                    : p.border.withValues(alpha: 0.55),
                                width: 1,
                              ),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _buildChatTile(
                            context,
                            convo,
                            currentUserId,
                            p,
                            isAdmin: isAdmin,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSyncErrorBanner(
      AppPalette p, AppLocalizations loc, String errorMsg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.danger.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.danger.withOpacity(0.30)),
      ),
      child: Row(
        children: [
          Icon(Icons.sync_problem_rounded, size: 18, color: p.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              errorMsg,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: p.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: _handleRefresh,
            child: Text(
              loc.retry,
              style: TextStyle(
                color: p.danger,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required AppPalette p,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ProCard(
      onTap: onTap,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
      borderColor: color.withOpacity(0.32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatTile(
    BuildContext context,
    Conversation convo,
    String currentUserId,
    AppPalette p, {
    required bool isAdmin,
  }) {
    final loc = AppLocalizations.of(context);
    final hasUnread = convo.unreadCount > 0;
    final isGroup = convo.isGroup;
    final badgeInfo = _resolveBadgeInfo(convo, p, loc);
    final displayTitle =
        MessagingService.instance.displayTitleFor(convo, currentUserId);
    final isolatedTitle = BidiTextHelper.isolateCompositeTitle(displayTitle);

    Widget lastMsgWidget;
    final preview = convo.lastMessage.trim();
    if (preview.startsWith('🎤') ||
        preview.startsWith('Voice message') ||
        preview.contains('(0:')) {
      final stripped = preview
          .replaceFirst(RegExp(r'^🎤\s*'), '')
          .replaceFirst(RegExp(r'^Voice message\s*', caseSensitive: false), '')
          .trim();
      final voiceLabel = stripped.isNotEmpty
          ? '${loc.translate('voicePreviewLabel')} $stripped'
          : loc.translate('voicePreviewLabel');
      lastMsgWidget = _buildPreviewWithIcon(
          Icons.mic_rounded, p.primary, voiceLabel, hasUnread, p);
    } else if (preview.startsWith('📷') ||
        preview.startsWith('🖼️') ||
        preview.toLowerCase().startsWith('photo')) {
      lastMsgWidget = _buildPreviewWithIcon(Icons.photo_rounded, p.info,
          loc.translate('photoPreviewLabel'), hasUnread, p);
    } else if (preview.startsWith('🎥') ||
        preview.toLowerCase().startsWith('video')) {
      lastMsgWidget = _buildPreviewWithIcon(Icons.videocam_rounded, p.info,
          loc.translate('videoOption'), hasUnread, p);
    } else if (preview.startsWith('📎') ||
        preview.toLowerCase().startsWith('document') ||
        preview.toLowerCase().startsWith('attachment')) {
      final strippedDoc = preview
          .replaceFirst(RegExp(r'^📎\s*'), '')
          .replaceFirst(
              RegExp(r'^(?:Document|Attachment)\s*:?\s*', caseSensitive: false),
              '')
          .trim();
      final docLabel = strippedDoc.isNotEmpty
          ? '${loc.translate('documentPreviewLabel')}: $strippedDoc'
          : loc.translate('documentPreviewLabel');
      lastMsgWidget = _buildPreviewWithIcon(
          Icons.attach_file_rounded, p.gold, docLabel, hasUnread, p);
    } else if (preview.isEmpty) {
      lastMsgWidget = Text(
        loc.translate('noMessagesYetPreview'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12.5,
          color: p.inkMuted,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w400,
        ),
      );
    } else {
      lastMsgWidget = Text(
        BidiTextHelper.isolate(preview),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12.5,
          color: hasUnread ? p.ink : p.inkSecondary,
          fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
        ),
      );
    }

    return InkWell(
      onTap: () => _openConversation(context, convo),
      onLongPress: () =>
          _showChatActionsMenu(context, convo, displayTitle, isAdmin),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            ProAvatar(
              name: displayTitle,
              radius: 23,
              color: badgeInfo.$2,
              icon: isGroup ? Icons.groups_rounded : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: BiDi-isolated Contact Name + Timestamp
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          isolatedTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: p.ink,
                            height: 1.25,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        loc.formatChatTimestamp(convo.lastMessageTime.toLocal()),
                        style: TextStyle(
                          fontSize: 11,
                          color: hasUnread ? p.primary : p.inkMuted,
                          fontWeight:
                              hasUnread ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  // Row 2: Role Badge + Actual Last Message Snippet + Unread Count
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeInfo.$2.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeInfo.$1,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: badgeInfo.$2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(child: lastMsgWidget),
                      if (convo.isPinned) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.push_pin_rounded,
                            size: 13, color: p.gold),
                      ],
                      if (hasUnread) ...[
                        const SizedBox(width: 6),
                        Container(
                          constraints: const BoxConstraints(
                              minWidth: 20, minHeight: 20),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            convo.unreadCount > 99
                                ? '99+'
                                : '${convo.unreadCount}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: p.onPrimary,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewWithIcon(
    IconData icon,
    Color iconColor,
    String text,
    bool hasUnread,
    AppPalette p,
  ) {
    return Row(
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: hasUnread ? p.ink : p.inkSecondary,
              fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  void _showChatActionsMenu(
    BuildContext context,
    Conversation convo,
    String displayTitle,
    bool isAdmin,
  ) {
    HapticFeedback.mediumImpact();
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Material(
              color: p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: p.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.inkMuted.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Row(
                      children: [
                        ProAvatar(
                          name: displayTitle,
                          radius: 18,
                          color: p.primary,
                          icon: convo.isGroup ? Icons.groups_rounded : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child:
                          Icon(Icons.edit_outlined, size: 19, color: p.primary),
                    ),
                    title: Text(
                      loc.translate('editChatAction'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      if (!mounted) return;
                      _showEditChatDialog(context, convo, displayTitle);
                    },
                  ),
                  if (isAdmin) ...[
                    Divider(height: 1, indent: 64, color: p.border),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.danger.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.delete_outline_rounded,
                            size: 19, color: p.danger),
                      ),
                      title: Text(
                        loc.translate('deleteChatAction'),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: p.danger,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        if (!mounted) return;
                        _confirmDeleteChat(context, convo, displayTitle);
                      },
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEditChatDialog(
    BuildContext context,
    Conversation convo,
    String currentDisplayTitle,
  ) async {
    final loc = AppLocalizations.of(context);
    final p = AppColors.of(context);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditChatDialog(
        convo: convo,
        initialTitle: currentDisplayTitle,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(loc.translate('chatUpdatedMsg')),
          backgroundColor: p.success,
        ),
      );
    }
  }

  Future<void> _confirmDeleteChat(
    BuildContext context,
    Conversation convo,
    String displayTitle,
  ) async {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: p.danger, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.translate('deleteChatConfirmTitle'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              displayTitle,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              loc.translate('deleteChatConfirmDesc'),
              style: TextStyle(
                fontSize: 13,
                color: p.inkSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(loc.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: p.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(loc.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(this.context);
    final res = await MessagingService.instance.deleteConversation(convo.id);
    if (!mounted) return;

    if (res['success'] == true) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(loc.translate('chatDeletedMsg')),
          backgroundColor: p.success,
        ),
      );
    } else {
      final msg = res['offline'] == true
          ? loc.translate('offlineActionRequiredMsg')
          : (res['error']?.toString() ?? loc.translate('actionFailedMsg'));
      messenger.showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: p.danger),
      );
    }
  }

  Future<void> _openNewChatSheet(BuildContext context) async {
    final p = AppColors.of(context);
    final selectedConvo = await showModalBottomSheet<Conversation>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ContactPickerSheet(palette: p),
    );
    if (selectedConvo != null && context.mounted) {
      _openConversation(context, selectedConvo);
    }
  }

  void _showTeacherMessageParentSheet(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final teacherId = AuthSessionService.instance.userId;
    final myClasses = HalaqahService.instance.getHalaqahsForTeacher(teacherId);
    final assignedHalaqah = myClasses.isNotEmpty
        ? myClasses.map((h) => h.name).join(' • ')
        : AuthSessionService.instance.assignedHalaqahName;
    final classStudents = myClasses.isNotEmpty
        ? StudentService.instance
            .getStudentsForHalaqahs(myClasses.map((h) => h.id))
        : StudentService.instance.getStudentsForHalaqah(
            assignedHalaqah,
            halaqahId: AuthSessionService.instance.assignedHalaqahId,
          );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return ProBottomSheetShell(
          title: loc.messageClassParentTitle,
          subtitle: loc.tr('selectParentFromCircle', {'circle': assignedHalaqah}),
          icon: Icons.chat_bubble_rounded,
          iconColor: p.primary,
          heightFactor: 0.65,
          child: classStudents.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: ProEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: loc.noStudentsInClassTitle,
                    message: loc.noStudentsInCircleMsg,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: classStudents.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final student = classStudents[idx];
                    return ProCard(
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);
                        Navigator.pop(ctx);
                        if (student.parentId == null ||
                            student.parentId!.isEmpty) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                loc.tr('noLinkedParentMsg',
                                    {'name': student.fullName}),
                              ),
                            ),
                          );
                          return;
                        }
                        try {
                          final convo = await MessagingService.instance
                              .startTeacherChatWithParent(
                            teacherId: AuthSessionService.instance.userId,
                            teacherName: AuthSessionService.instance.userName,
                            parentId: student.parentId!,
                            parentName: student.parentName,
                            studentName: student.fullName,
                            halaqahId: student.halaqahId,
                          );
                          final displayTitle = MessagingService.instance
                              .displayTitleFor(
                                  convo, AuthSessionService.instance.userId);
                          navigator.push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                conversationId: convo.id,
                                conversationTitle: displayTitle,
                                targetRole: 'parent',
                              ),
                            ),
                          );
                        } catch (e) {
                          debugPrint(
                              '[MessagesTab] Teacher chat open failed: $e');
                          final friendly = e is OfflineActionException
                              ? loc.translate('offlineActionRequiredMsg')
                              : loc.translate('unableToOpenChatMsg');
                          messenger.showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              content: Text(friendly),
                              backgroundColor: p.danger,
                            ),
                          );
                        }
                      },
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ProAvatar(
                            name: student.parentName,
                            radius: 20,
                            color: p.gold,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  student.parentName,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  myClasses.length > 1
                                      ? '${student.fullName} • ${student.halaqahName} • ${student.parentPhone}'
                                      : loc.tr('studentContactMeta', {
                                          'name': student.fullName,
                                          'phone': student.parentPhone,
                                        }),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 18,
                            color: p.primary,
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  void _showFloatingErrorSnackBar(
    BuildContext context,
    String message,
    AppPalette p,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        backgroundColor: p.danger,
        content: Text(message),
      ),
    );
  }

  Future<void> _startParentDirectChat(BuildContext context,
      {required String role}) async {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final children = StudentService.instance.getStudentsForParent(
      AuthSessionService.instance.userId,
      parentEmail: AuthSessionService.instance.userEmail,
    );
    final selectedId = AuthSessionService.instance.selectedChildIdNotifier.value;
    final child = children.isEmpty
        ? null
        : children.firstWhere(
            (c) => c.id == selectedId,
            orElse: () => children.first,
          );
    final childHalaqahId = child?.halaqahId;
    final childHalaqah = child?.halaqahName ?? loc.studyCircleFallback;
    final halaqahs = HalaqahService.instance.halaqahs;
    final hMatch = (childHalaqahId != null && childHalaqahId.isNotEmpty)
        ? halaqahs.where((h) => h.id == childHalaqahId)
        : halaqahs.where(
            (h) => h.name.toLowerCase() == childHalaqah.toLowerCase());
    final teacherName =
        (hMatch.isNotEmpty && hMatch.first.teacherName != 'Unassigned')
            ? hMatch.first.teacherName
            : loc.translate('assignedUstazTitle');
    final teacherId = hMatch.isNotEmpty ? hMatch.first.teacherId : null;

    try {
      final convo = await MessagingService.instance.startParentChat(
        parentId: AuthSessionService.instance.userId,
        parentName: AuthSessionService.instance.userName,
        targetRole: role,
        targetName: role == 'teacher'
            ? teacherName
            : loc.translate('centerDirectorTitle'),
        targetId: role == 'teacher' ? teacherId : null,
        halaqahId: childHalaqahId,
        halaqahName: childHalaqah,
      );

      if (context.mounted) {
        _openConversation(context, convo);
      }
    } catch (e) {
      debugPrint('[MessagesTab] Direct chat open failed: $e');
      if (context.mounted) {
        final friendly = e is OfflineActionException
            ? loc.translate('offlineActionRequiredMsg')
            : loc.translate('unableToOpenChatMsg');
        _showFloatingErrorSnackBar(context, friendly, p);
      }
    }
  }

  void _showAdminActionSheet(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final registeredParents = StudentService.instance.getRegisteredParents();
    final halaqahs = HalaqahService.instance.halaqahs;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final ctxLoc = AppLocalizations.of(ctx);
        return ProBottomSheetShell(
          title: ctxLoc.adminMessagingHubTitle,
          subtitle: ctxLoc.adminMessagingHubSubtitle,
          icon: Icons.forum_rounded,
          iconColor: p.primary,
          heightFactor: 0.44,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ProCard(
                onTap: () {
                  Navigator.pop(ctx);
                  _openNewChatSheet(context);
                },
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: p.gold.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.person_search_rounded, color: p.gold),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctxLoc.messageTeacherOrParent,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            ctxLoc.browseActiveContacts,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Directionality.of(ctx) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: p.inkMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ProCard(
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  Navigator.pop(ctx);
                  final firstHalaqah =
                      halaqahs.isNotEmpty ? halaqahs.first : null;
                  final circleStudents = firstHalaqah != null
                      ? StudentService.instance.getStudentsForHalaqah(
                          firstHalaqah.name,
                          halaqahId: firstHalaqah.id,
                        )
                      : null;
                  final List<String> parentIds =
                      circleStudents != null && circleStudents.isNotEmpty
                          ? circleStudents
                              .map((s) => s.parentId ?? '')
                              .where((id) => id.isNotEmpty)
                              .toSet()
                              .toList()
                          : registeredParents.map((par) => par['id']!).toList();
                  final List<String> parentNames =
                      circleStudents != null && circleStudents.isNotEmpty
                          ? parentIds.map((pid) {
                              final match = circleStudents
                                  .where((s) => s.parentId == pid)
                                  .toList();
                              return match.isNotEmpty
                                  ? match.first.parentName
                                  : loc.roleParent;
                            }).toList()
                          : registeredParents
                              .map((par) => par['name']!)
                              .toList();

                  final groupName = firstHalaqah != null
                      ? loc.tr('circleParentsGroupName', {
                          'circle': firstHalaqah.name,
                        })
                      : loc.translate('studyCircleParentsGroupFallback');
                  try {
                    final convo = await MessagingService.instance.createGroup(
                      title: groupName,
                      parentIds: parentIds,
                      parentNames: parentNames,
                      halaqahId: firstHalaqah?.id,
                    );
                    navigator.push(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          conversationId: convo.id,
                          conversationTitle: convo.title,
                          targetRole: convo.groupType,
                        ),
                      ),
                    );
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          loc.tr('failedToCreateGroupMsg', {
                            'error': SupabaseService.cleanErrorMessage(e),
                          }),
                        ),
                        backgroundColor: p.danger,
                      ),
                    );
                  }
                },
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: p.primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.groups_rounded, color: p.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.createParentGroupTitle,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            loc.createParentGroupSubtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: p.inkMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  (String, Color) _resolveBadgeInfo(
    Conversation convo,
    AppPalette p,
    AppLocalizations loc,
  ) {
    final lowerTitle = convo.title.toLowerCase();
    if (convo.groupType == 'direct_admin' ||
        lowerTitle.contains('director') ||
        lowerTitle.contains('admin')) {
      return (loc.localizedRoleBadge('director'), p.gold);
    } else if (convo.groupType == 'direct_teacher' ||
        lowerTitle.contains('ustaz') ||
        lowerTitle.contains('teacher')) {
      return (loc.localizedRoleBadge('teacher'), p.primary);
    } else if (convo.isGroup) {
      return (loc.localizedRoleBadge('group'), p.info);
    } else {
      return (loc.localizedRoleBadge('parent'), p.gold);
    }
  }
}

class _ContactPickerSheet extends StatefulWidget {
  final AppPalette palette;

  const _ContactPickerSheet({required this.palette});

  @override
  State<_ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<_ContactPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  late Future<List<Map<String, dynamic>>> _contactsFuture;
  String _query = '';
  bool _isOpeningChat = false;

  @override
  void initState() {
    super.initState();
    _contactsFuture = MessagingService.instance.fetchMessageableContacts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _contactsFuture = MessagingService.instance.fetchMessageableContacts();
    });
  }

  (String, Color) _roleMeta(String role, AppPalette p, AppLocalizations loc) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return (loc.localizedRoleBadge('superadmin'), p.gold);
      case 'admin':
        return (loc.localizedRoleBadge('director'), p.gold);
      case 'teacher':
        return (loc.localizedRoleBadge('teacher'), p.primary);
      default:
        return (loc.localizedRoleBadge('parent'), p.info);
    }
  }

  Future<void> _selectContact(Map<String, dynamic> contact) async {
    if (_isOpeningChat) return;
    final p = widget.palette;
    final loc = AppLocalizations.of(context);
    final id = contact['id']?.toString() ?? '';
    final name = contact['full_name']?.toString().trim() ?? '';
    final email = contact['email']?.toString().trim() ?? '';
    final role = contact['role']?.toString() ?? 'parent';
    final displayName =
        name.isNotEmpty ? name : (email.isNotEmpty ? email : loc.userFallback);

    setState(() => _isOpeningChat = true);
    try {
      final convo = await MessagingService.instance.startDirectChatWithContact(
        otherUserId: id,
        otherName: displayName,
        otherRole: role,
      );
      if (!mounted) return;
      Navigator.pop(context, convo);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isOpeningChat = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            loc.tr('couldNotStartChatMsg', {
              'error': SupabaseService.cleanErrorMessage(e),
            }),
          ),
          backgroundColor: p.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final loc = AppLocalizations.of(context);
    return ProBottomSheetShell(
      title: loc.startNewChat,
      subtitle: loc.chooseContactSubtitle,
      icon: Icons.add_comment_rounded,
      iconColor: p.primary,
      heightFactor: 0.72,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: ProSearchField(
              controller: _searchCtrl,
              hintText: loc.filterContactsHint,
              query: _query,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          if (_isOpeningChat)
            LinearProgressIndicator(
              color: p.primary,
              backgroundColor: p.primarySoft,
              minHeight: 2,
            ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _contactsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: p.primary),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: ProEmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: loc.couldNotLoadMessages,
                      message: SupabaseService.cleanErrorMessage(
                          snapshot.error ?? loc.unknownError),
                      actionLabel: loc.retry,
                      onAction: _reload,
                    ),
                  );
                }

                final contacts = snapshot.data ?? [];
                final filtered = _query.isEmpty
                    ? contacts
                    : contacts.where((c) {
                        final n = (c['full_name'] ?? '').toString().toLowerCase();
                        final e = (c['email'] ?? '').toString().toLowerCase();
                        final r = (c['role'] ?? '').toString().toLowerCase();
                        return n.contains(_query) ||
                            e.contains(_query) ||
                            r.contains(_query);
                      }).toList();

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: ProEmptyState(
                      icon: Icons.people_outline_rounded,
                      title: loc.noContactsAvailable,
                      message: contacts.isEmpty
                          ? loc.chooseContactSubtitle
                          : loc.noChatsMatching,
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final contact = filtered[idx];
                    final name = (contact['full_name'] ?? '').toString().trim();
                    final email = (contact['email'] ?? '').toString().trim();
                    final role = (contact['role'] ?? 'parent').toString();
                    final avatarUrl = contact['avatar_url']?.toString();
                    final displayName = name.isNotEmpty
                        ? name
                        : (email.isNotEmpty ? email : loc.userFallback);
                    final roleMeta = _roleMeta(role, p, loc);

                    return ProCard(
                      onTap: _isOpeningChat
                          ? null
                          : () => _selectContact(contact),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ProAvatar(
                            name: displayName,
                            imageUrl: avatarUrl,
                            radius: 20,
                            color: roleMeta.$2,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        displayName,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: p.ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    ProStatusPill(
                                      label: roleMeta.$1,
                                      color: roleMeta.$2,
                                    ),
                                  ],
                                ),
                                if (email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    email,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.inkSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            color: p.inkMuted,
                          ),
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
    );
  }
}

class _EditChatDialog extends StatefulWidget {
  final Conversation convo;
  final String initialTitle;

  const _EditChatDialog({
    required this.convo,
    required this.initialTitle,
  });

  @override
  State<_EditChatDialog> createState() => _EditChatDialogState();
}

class _EditChatDialogState extends State<_EditChatDialog> {
  late final TextEditingController _titleCtrl;
  late bool _isPinned;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _isPinned = widget.convo.isPinned;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final loc = AppLocalizations.of(context);
    final clean = _titleCtrl.text.trim();
    if (clean.isEmpty) {
      setState(() => _error = loc.translate('chatNameLabel'));
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final res = await MessagingService.instance.updateConversation(
      conversationId: widget.convo.id,
      title: clean,
      isPinned: _isPinned,
    );

    if (!mounted) return;
    if (res['success'] == true) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = res['offline'] == true
            ? loc.translate('offlineActionRequiredMsg')
            : (res['error']?.toString() ?? loc.translate('actionFailedMsg'));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);

    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.border),
      ),
      title: Text(
        loc.translate('editChatTitle'),
        style: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: p.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            enabled: !_isSaving,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(color: p.ink, fontSize: 14),
            decoration: InputDecoration(
              labelText: loc.translate('chatNameLabel'),
              filled: true,
              fillColor: p.surfaceSubtle,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _isSaving
                ? null
                : () => setState(() => _isPinned = !_isPinned),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    _isPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    size: 19,
                    color: _isPinned ? p.gold : p.inkMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      loc.translate('pinChatLabel'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Switch(
                    value: _isPinned,
                    onChanged: _isSaving
                        ? null
                        : (v) => setState(() => _isPinned = v),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                _error!,
                style: TextStyle(color: p.danger, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: p.primary,
            foregroundColor: p.onPrimary,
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
              : Text(loc.translate('saveChanges')),
        ),
      ],
    );
  }
}
