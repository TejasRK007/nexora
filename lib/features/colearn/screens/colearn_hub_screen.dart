import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/nexora_card.dart';
import '../../../providers/auth_provider.dart';
import '../providers/skill_provider.dart';
import '../providers/matching_provider.dart';
import '../providers/exchange_provider.dart';
import '../providers/colearn_chat_provider.dart';
import '../providers/call_invitation_provider.dart';
import '../widgets/peer_match_card.dart';
import '../widgets/exchange_request_card.dart';
import '../../../navigation/app_router.dart';

/// Helper: send a real-time call invitation via Firestore.
Future<void> _sendCallInvitationFromHub({
  required BuildContext context,
  required String calleeId,
  required String calleeName,
  required String callType,
  String? callerTeaches,
  String? calleeTeaches,
}) async {
  final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
  final callerName =
      context.read<AuthProvider>().currentUserData?.name ?? 'You';

  final inv =
      await context.read<CallInvitationProvider>().sendCallInvitation(
            callerId: uid,
            callerName: callerName,
            calleeId: calleeId,
            calleeName: calleeName,
            callType: callType,
            callerTeaches: callerTeaches,
            calleeTeaches: calleeTeaches,
          );

  if (inv == null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Failed to send call invitation. Try again.'),
        backgroundColor: AppColors.error,
      ),
    );
  }
}

/// Main Colearn hub — replaces the old static ColearnScreen.
/// Shows profile status, matches, requests, and active exchanges.
class ColearnHubScreen extends StatefulWidget {
  const ColearnHubScreen({super.key});

  @override
  State<ColearnHubScreen> createState() => _ColearnHubScreenState();
}

class _ColearnHubScreenState extends State<ColearnHubScreen> {
  bool _initialized = false;
  bool _matchesComputed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  void _initData() {
    if (_initialized) return;
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) return;
    _initialized = true;

    context.read<SkillProvider>().listenToProfile(uid);
    context.read<ExchangeProvider>().listenToRequests(uid);
    context.read<MatchingProvider>().listenToMatches(uid);
    context.read<ColearnChatProvider>().listenToChatSessions(uid);

    // Compute match suggestions once profile loads
    _computeMatchesWhenReady();
  }

  void _computeMatchesWhenReady() async {
    // Retry up to 10 times (5 seconds total) waiting for profile to load
    for (int i = 0; i < 10; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      final profile = context.read<SkillProvider>().profile;
      if (profile != null && profile.knownSkills.isNotEmpty) {
        _matchesComputed = true;
        context.read<MatchingProvider>().computeMatches(profile);
        debugPrint('[ColearnHub] Matches computed after ${(i + 1) * 500}ms');
        return;
      }
    }
    debugPrint('[ColearnHub] WARNING: Profile still null after 5s — no matches computed');
  }

  void _refreshMatches() {
    final profile = context.read<SkillProvider>().profile;
    if (profile != null) {
      context.read<MatchingProvider>().computeMatches(profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final skillProvider = context.watch<SkillProvider>();
    final hasProfile = skillProvider.hasProfile;

    // Reactively compute matches when profile arrives (catches any race condition)
    if (hasProfile && !_matchesComputed) {
      _matchesComputed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<MatchingProvider>().computeMatches(skillProvider.profile!);
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _refreshMatches(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader().animate().fadeIn(duration: 400.ms),
                const SizedBox(height: 20),
                if (!hasProfile) ...[
                  _buildSetupCard(),
                ] else ...[
                  _buildQuickActions(),
                  const SizedBox(height: 24),
                  _buildIncomingRequests(),
                  const SizedBox(height: 24),
                  _buildTopMatches(),
                  const SizedBox(height: 24),
                  _buildActiveChats(),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryMuted,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Text(
                'Peer-to-Peer',
                style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontSize: 10),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text('Colearn 🚀', style: AppTypography.h1),
        const SizedBox(height: 4),
        Text(
          'Exchange skills with peers through live learning sessions.',
          style: AppTypography.caption,
        ),
      ],
    );
  }

  Widget _buildSetupCard() {
    return NexoraCard(
      gradient: AppColors.primaryGradient,
      border: Border.all(color: Colors.transparent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Create Your Skill Profile',
                        style: AppTypography.h4.copyWith(color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                      'Tell us what you know and what you want to learn to find matching peers.',
                      style: AppTypography.caption.copyWith(color: Colors.white.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.pushNamed(context, AppRouter.colearnProfile);
                // Refresh after profile setup
                _computeMatchesWhenReady();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Get Started', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1);
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        _QuickActionTile(
          icon: Icons.explore_rounded,
          label: 'Discover',
          color: AppColors.primary,
          onTap: () => Navigator.pushNamed(context, AppRouter.discoverPeers),
        ),
        const SizedBox(width: 12),
        _QuickActionTile(
          icon: Icons.swap_horiz_rounded,
          label: 'Requests',
          color: AppColors.warning,
          badge: context.watch<ExchangeProvider>().pendingCount,
          onTap: () => Navigator.pushNamed(context, AppRouter.exchangeRequests),
        ),
        const SizedBox(width: 12),
        _QuickActionTile(
          icon: Icons.timeline_rounded,
          label: 'Progress',
          color: AppColors.success,
          onTap: () => Navigator.pushNamed(context, AppRouter.colearnProgress),
        ),
        const SizedBox(width: 12),
        _QuickActionTile(
          icon: Icons.edit_rounded,
          label: 'Profile',
          color: const Color(0xFF7C4DFF),
          onTap: () async {
            await Navigator.pushNamed(context, AppRouter.colearnProfile);
            _refreshMatches();
          },
        ),
      ],
    ).animate().fadeIn(delay: 100.ms, duration: 400.ms);
  }

  Widget _buildIncomingRequests() {
    final incoming = context.watch<ExchangeProvider>().incoming;
    if (incoming.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Incoming Requests', Icons.inbox_rounded, AppColors.warning),
        const SizedBox(height: 12),
        ...incoming.take(3).map((req) => ExchangeRequestCard(
              request: req,
              isIncoming: true,
              onAccept: () => context.read<ExchangeProvider>().acceptRequest(req),
              onReject: () => context.read<ExchangeProvider>().rejectRequest(req.id),
              onNavigateToChat: (chatId, peerId) {
                Navigator.pushNamed(
                  context,
                  AppRouter.colearnChat,
                  arguments: {'chatId': chatId, 'peerId': peerId},
                );
              },
              onStartVideoSession: ({
                required calleeId,
                required calleeName,
                required callType,
                callerTeaches,
                calleeTeaches,
              }) =>
                  _sendCallInvitationFromHub(
                    context: context,
                    calleeId: calleeId,
                    calleeName: calleeName,
                    callType: callType,
                    callerTeaches: callerTeaches,
                    calleeTeaches: calleeTeaches,
                  ),
            )),
      ],
    );
  }

  Widget _buildTopMatches() {
    final matchingProvider = context.watch<MatchingProvider>();
    final suggestions = matchingProvider.suggestions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _sectionTitle('Top Matches', Icons.auto_awesome, AppColors.primary)),
            if (suggestions.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.pushNamed(context, AppRouter.discoverPeers),
                child: Text('View All', style: AppTypography.caption.copyWith(color: AppColors.primary)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (matchingProvider.isLoading)
          const Center(child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ))
        else if (suggestions.isEmpty)
          NexoraCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.search_rounded, size: 40, color: AppColors.onSurfaceDim),
                    const SizedBox(height: 8),
                    Text('No matches yet', style: AppTypography.bodyMedium),
                    Text('Both users need skill profiles to match', style: AppTypography.caption),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _refreshMatches,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...suggestions.take(3).map((s) => PeerMatchCard(
                suggestion: s,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRouter.peerProfile,
                  arguments: {'peerId': s.peerId},
                ),
              )),
      ],
    );
  }

  Widget _buildActiveChats() {
    final chats = context.watch<ColearnChatProvider>().chatSessions;
    if (chats.isEmpty) return const SizedBox.shrink();
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Active Conversations', Icons.chat_rounded, AppColors.info),
        const SizedBox(height: 12),
        ...chats.take(3).map((chat) {
          final otherUid = chat.otherParticipant(uid);
          final unread = chat.unreadFor(uid);
          return NexoraCard(
            onTap: () => Navigator.pushNamed(
              context,
              AppRouter.colearnChat,
              arguments: {'chatId': chat.id, 'peerId': otherUid},
            ),
            margin: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: Icon(Icons.person, size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Peer Chat', style: AppTypography.labelMedium),
                      if (chat.lastMessage != null)
                        Text(
                          chat.lastMessage!,
                          style: AppTypography.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (unread > 0)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms);
        }),
      ],
    );
  }

  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(title, style: AppTypography.h4),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final int badge;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: color, size: 24),
                  if (badge > 0)
                    Positioned(
                      top: -6,
                      right: -8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: Text('$badge',
                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(label, style: AppTypography.labelSmall.copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
