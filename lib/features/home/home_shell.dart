import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';
import 'package:provider/provider.dart';
import '../../navigation/app_router.dart';
import '../analytics/providers/analytics_provider.dart';
import '../colearn/providers/call_invitation_provider.dart';
import '../colearn/widgets/incoming_call_overlay.dart';
import 'home_screen.dart';
import '../learn/learn_screen.dart';
import '../colearn/screens/colearn_hub_screen.dart';
import '../contests/screens/contests_home_screen.dart';
import '../progress/progress_screen.dart';
import '../settings/settings_screen.dart';

/// Home Shell — top header (profile + search + bell) with tab bar beneath it.
/// Wraps the entire shell in the real-time incoming-call + outgoing-call overlays.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  bool _callListenersStarted = false;

  void _switchTab(int index) => setState(() => _currentIndex = index);

  static const List<String> _tabLabels = [
    'Home',
    'Learn',
    'Co-Learn',
    'Contests',
    'Progress'
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_callListenersStarted) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid != null) {
        _callListenersStarted = true;
        // Start real-time incoming call listener
        context.read<CallInvitationProvider>().listenForIncoming(uid);
        // Start analytics listener globally — so quiz/teachback data
        // updates analytics even when the Progress tab is not open.
        // Defer to post-frame to avoid notifyListeners during build.
        final analytics = context.read<AnalyticsProvider>();
        analytics.listenUserDoc(uid);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          analytics.refreshAggregate(uid);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wrap in both overlays — incoming (callee) and outgoing (caller)
    return IncomingCallOverlay(
      child: OutgoingCallOverlay(
        child: Scaffold(
          backgroundColor: AppColors.scaffold,
          body: Column(
            children: [
              _buildTopHeader(context),
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: [
                    HomeScreen(onSwitchTab: _switchTab),
                    LearnScreen(onSwitchTab: _switchTab),
                    const ColearnHubScreen(),
                    const ContestsHomeScreen(),
                    const ProgressScreen(),
                    const SettingsScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUserData;
    final name = user?.name ?? 'Student';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';

    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Row 1: Profile + Name + Search + Bell ──
              Row(
                children: [
                  // Profile avatar — taps to Settings/Profile tab
                  GestureDetector(
                    onTap: () => _switchTab(5),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        border: _currentIndex == 5
                            ? Border.all(color: AppColors.primary, width: 2.5)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Name + subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              name,
                              style: AppTypography.h4.copyWith(fontSize: 16),
                            ),
                            const SizedBox(width: 5),
                            const Text('👋', style: TextStyle(fontSize: 15)),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Let\'s Start your learning journey',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Streak badge
                  StreamBuilder(
                    stream: context
                        .read<DataProvider>()
                        .getUserStream(user?.uid ?? ''),
                    builder: (context, snapshot) {
                      final userData =
                          snapshot.data?.data() as Map<String, dynamic>?;
                      final streak = userData?['streakDays'] ?? 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryMuted,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Text('🔥', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 4),
                            Text(
                              '$streak',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(width: 10),

                  // Bell button (with unread dot)
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRouter.notifications),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.borderLight, width: 1.5),
                        color: AppColors.surfaceLight,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(
                            Icons.notifications_outlined,
                            size: 19,
                            color: AppColors.onSurface,
                          ),
                          Positioned(
                            top: 9,
                            right: 9,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.surface, width: 1),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Row 2: Pill tab bar ──
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: AppColors.border, width: 1),
                  color: AppColors.scaffold,
                ),
                child: Row(
                  children: List.generate(_tabLabels.length, (i) {
                    final isActive = _currentIndex == i;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _switchTab(i),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Center(
                            child: Text(
                              _tabLabels[i],
                              style: AppTypography.labelMedium.copyWith(
                                fontSize: 12,
                                color: isActive
                                    ? AppColors.onPrimary
                                    : AppColors.onSurfaceVariant,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
