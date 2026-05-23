import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Notifications Screen — grouped by Today / Earlier, with read/unread state.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<Map<String, dynamic>> _items;

  static const Map<String, IconData> _iconMap = {
    'calculate': Icons.calculate_rounded,
    'lightbulb': Icons.lightbulb_rounded,
    'support_agent': Icons.support_agent_rounded,
    'quiz': Icons.quiz_rounded,
    'auto_stories': Icons.auto_stories_rounded,
    'emoji_events': Icons.emoji_events_rounded,
  };

  @override
  void initState() {
    super.initState();
    // Inline notification data — will be replaced by Firestore stream later
    _items = [
      {'title': 'Quiz Reminder', 'message': 'You have a pending Algebra quiz due today.', 'icon': 'quiz', 'time': '10 min ago', 'group': 'Today', 'isRead': false},
      {'title': 'New Lesson Available', 'message': 'Quadratic Equations module is now live!', 'icon': 'auto_stories', 'time': '1h ago', 'group': 'Today', 'isRead': false},
      {'title': 'AI Tutor Tip', 'message': 'Try the AI Tutor for help with Calculus integration.', 'icon': 'support_agent', 'time': '3h ago', 'group': 'Today', 'isRead': true},
      {'title': 'Achievement Unlocked!', 'message': 'You earned the "7-Day Streak" badge! 🎉', 'icon': 'emoji_events', 'time': 'Yesterday', 'group': 'Earlier', 'isRead': true},
      {'title': 'Study Insight', 'message': 'You spent 2.5h on Physics last week. Keep it up!', 'icon': 'lightbulb', 'time': '2 days ago', 'group': 'Earlier', 'isRead': true},
      {'title': 'Math Practice', 'message': 'Review your weak areas in Trigonometry.', 'icon': 'calculate', 'time': '3 days ago', 'group': 'Earlier', 'isRead': true},
    ];
  }

  int get _unreadCount => _items.where((n) => n['isRead'] == false).length;

  void _markAllRead() {
    setState(() {
      for (final n in _items) {
        n['isRead'] = true;
      }
    });
  }

  void _markRead(int index) {
    if (_items[index]['isRead'] == true) return;
    setState(() => _items[index]['isRead'] = true);
  }

  @override
  Widget build(BuildContext context) {
    final todayItems = _items.where((n) => n['group'] == 'Today').toList();
    final earlierItems = _items.where((n) => n['group'] == 'Earlier').toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Notifications', style: AppTypography.h4),
                        if (_unreadCount > 0)
                          Text(
                            '$_unreadCount unread',
                            style: AppTypography.caption.copyWith(color: AppColors.primary),
                          ),
                      ],
                    ),
                  ),
                  if (_unreadCount > 0)
                    GestureDetector(
                      onTap: _markAllRead,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          'Mark all read',
                          style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
            ).animate().fadeIn(duration: 350.ms),

            // ── Notification list ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  if (todayItems.isNotEmpty) ...[
                    _buildGroupLabel('Today'),
                    ...todayItems.asMap().entries.map((entry) {
                      final globalIndex = _items.indexOf(entry.value);
                      return _buildNotifTile(entry.value, globalIndex, entry.key);
                    }),
                    const SizedBox(height: 8),
                  ],
                  if (earlierItems.isNotEmpty) ...[
                    _buildGroupLabel('Earlier'),
                    ...earlierItems.asMap().entries.map((entry) {
                      final globalIndex = _items.indexOf(entry.value);
                      return _buildNotifTile(entry.value, globalIndex, todayItems.length + entry.key);
                    }),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.onSurfaceVariant,
          letterSpacing: 1.2,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildNotifTile(Map<String, dynamic> notif, int globalIndex, int animIndex) {
    final isRead = notif['isRead'] as bool;
    final icon = _iconMap[notif['icon']] ?? Icons.notifications_rounded;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _markRead(globalIndex),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isRead ? AppColors.surface : AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isRead ? AppColors.border : AppColors.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon container
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: isRead ? AppColors.surfaceLight : AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif['title'] as String,
                            style: AppTypography.labelMedium.copyWith(
                              fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                        ),
                        // Unread dot
                        if (!isRead)
                          Container(
                            width: 8, height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notif['message'] as String,
                      style: AppTypography.bodySmall.copyWith(height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notif['time'] as String,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate(delay: Duration(milliseconds: 80 * animIndex)).fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0);
  }
}
