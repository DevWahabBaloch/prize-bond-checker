import 'package:prize_bond_checking_app/config/strings/notifications_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with SingleTickerProviderStateMixin {
  late final _storage = AuthService.requireStorage();

  late TabController _tabController;
  final NotificationService _service = NotificationService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<AppNotification> _filtered(NotificationType? type) {
    if (type == null) return _service.notifications(_storage).toList();
    return _service.notifications(_storage).where((n) => n.type == type).toList();
  }

  Future<void> _markAllRead() async {
    await _service.markAllAsRead(_storage);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(NotificationsStrings.allNotificationsMarkedAsRead),
        backgroundColor: AppColors.brandBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _clearAll() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(NotificationsStrings.clearAll),
        content: const Text(NotificationsStrings.areYouSureYouWantToDelete),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(NotificationsStrings.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(context);
              await _service.clearAll(_storage);
            },
            child: const Text(NotificationsStrings.clearAll, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _storage.notifications,
      builder: (_, _, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildList(_filtered(null)),
                  _buildList(_filtered(NotificationType.win)),
                  _buildList(_filtered(NotificationType.newDraw)..addAll(_filtered(NotificationType.resultsAvailable))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final unread = _service.unreadCount(_storage);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.brandBlue, AppColors.brandPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 50, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const Expanded(
                child: Text(
                  NotificationsStrings.notifications,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),

              if (unread > 0)
                TextButton(
                  onPressed: _markAllRead,
                  child: const Text(NotificationsStrings.markAllRead, style: TextStyle(color: Colors.white, fontSize: 13)),
                ),

              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (v) {
                  if (v == NotificationsStrings.clear) _clearAll();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: NotificationsStrings.clear,
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: AppColors.error),
                        SizedBox(width: 8),
                        Text(NotificationsStrings.clearAll2),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.notifications_active, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    unread > 0 ? '$unread${NotificationsStrings.unreadNotification}${unread > 1 ? NotificationsStrings.s : StringTokens.empty}' : NotificationsStrings.allCaughtUp,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: AppColors.brandBlue,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.brandBlue,
        indicatorWeight: 3,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(NotificationsStrings.all),
                if (_service.unreadCount(_storage) > 0) ...[const SizedBox(width: 6), _badge(_service.unreadCount(_storage))],
              ],
            ),
          ),
          const Tab(text: NotificationsStrings.wins),
          const Tab(text: NotificationsStrings.draws),
        ],
      ),
    );
  }

  Widget _badge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(10)),
      child: Text(
        '$count',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildList(List<AppNotification> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.blueTint, Color(0xFFF5F3FF)]),
                borderRadius: BorderRadius.circular(40),
              ),
              child: const Icon(Icons.notifications_none, size: 40, color: AppColors.brandPurple),
            ),
            const SizedBox(height: 16),
            const Text(
              NotificationsStrings.noNotificationsHere,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            const Text(NotificationsStrings.wellNotifyYouWhenSomethingHappens, style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final n = items[index];
        return _NotificationCard(
          notification: n,
          onTap: () => _service.markAsRead(_storage, n.id),
          onDismiss: () => _service.deleteNotification(_storage, n.id),
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _NotificationCard({required this.notification, required this.onTap, required this.onDismiss});

  _TypeConfig get _config {
    switch (notification.type) {
      case NotificationType.win:
        return _TypeConfig(
          icon: Icons.emoji_events_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)]),
          badgeText: NotificationsStrings.win,
          badgeColor: const Color(0xFFF59E0B),
          badgeBg: const Color(0xFFFEF3C7),
        );
      case NotificationType.newDraw:
        return _TypeConfig(
          icon: Icons.calendar_today_rounded,
          gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
          badgeText: NotificationsStrings.draw,
          badgeColor: AppColors.brandBlue,
          badgeBg: AppColors.blueTint,
        );
      case NotificationType.resultsAvailable:
        return _TypeConfig(
          icon: Icons.checklist_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF059669), Color(0xFF10B981)]),
          badgeText: NotificationsStrings.results,
          badgeColor: const Color(0xFF059669),
          badgeBg: const Color(0xFFD1FAE5),
        );
      default:
        return _TypeConfig(
          icon: Icons.notifications_rounded,
          gradient: const LinearGradient(colors: [AppColors.textSecondary, Color(0xFF9CA3AF)]),
          badgeText: NotificationsStrings.info,
          badgeColor: AppColors.textSecondary,
          badgeBg: const Color(0xFFF3F4F6),
        );
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return NotificationsStrings.justNow;
    if (diff.inMinutes < 60) return '${diff.inMinutes}${NotificationsStrings.mAgo}';
    if (diff.inHours < 24) return '${diff.inHours}${NotificationsStrings.hAgo}';
    if (diff.inDays == 1) return NotificationsStrings.yesterday;
    return '${diff.inDays}${NotificationsStrings.dAgo}';
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _config;
    final isUnread = !notification.isRead;

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      onDismissed: (_) => onDismiss(),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: isUnread ? AppColors.blueTint : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isUnread ? AppColors.brandBlue.withOpacity(0.2) : AppColors.border),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(gradient: cfg.gradient, borderRadius: BorderRadius.circular(14)),
                child: Icon(cfg.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6, top: 4),
                            decoration: const BoxDecoration(color: AppColors.brandBlue, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    Text(notification.body, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: cfg.badgeBg, borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            cfg.badgeText,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: cfg.badgeColor),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_timeAgo(notification.timestamp), style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
                      ],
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
}

class _TypeConfig {
  final IconData icon;
  final LinearGradient gradient;
  final String badgeText;
  final Color badgeColor;
  final Color badgeBg;

  _TypeConfig({
    required this.icon,
    required this.gradient,
    required this.badgeText,
    required this.badgeColor,
    required this.badgeBg,
  });
}
