import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/contest_model.dart';
import '../providers/contest_provider.dart';
import 'contest_lobby_screen.dart';
import 'create_contest_sheet.dart';
import 'leaderboard_screen.dart';

/// Contests hub — live / upcoming lists, discover types, join-by-code.
class ContestsHomeScreen extends StatefulWidget {
  const ContestsHomeScreen({super.key});

  @override
  State<ContestsHomeScreen> createState() => _ContestsHomeScreenState();
}

class _ContestsHomeScreenState extends State<ContestsHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ContestProvider>().startListening();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(child: _buildTabContent()),
          ],
        ),
      ),
      floatingActionButton: _buildFab(),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'Compete & Learn',
                  style: AppTypography.labelSmall
                      .copyWith(color: AppColors.primary, fontSize: 10),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Global leaderboard',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LeaderboardScreen(),
                  ),
                ),
                icon: const Icon(Icons.emoji_events_rounded,
                    color: AppColors.warning),
              ),
              GestureDetector(
                onTap: _showJoinByCodeSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.qr_code_rounded,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Join Code',
                        style: AppTypography.labelSmall
                            .copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Contests 🏆', style: AppTypography.h1),
          const SizedBox(height: 4),
          Text(
            'Compete in realtime quiz battles. Win XP & climb rankings.',
            style: AppTypography.caption,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      child: TabBar(
        controller: _tabController,
        indicatorColor: AppColors.primary,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.onSurfaceVariant,
        labelStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
        tabs: const [
          Tab(text: 'Live'),
          Tab(text: 'Upcoming'),
          Tab(text: 'Discover'),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    return TabBarView(
      controller: _tabController,
      children: const [
        _ContestList(filter: 'live'),
        _ContestList(filter: 'upcoming'),
        _DiscoverTab(),
      ],
    );
  }

  Widget _buildFab() {
    return FloatingActionButton.extended(
      onPressed: _showCreateContestSheet,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded),
      label: Text('Create',
          style: AppTypography.labelMedium.copyWith(color: Colors.white)),
    ).animate().scale(delay: 500.ms, duration: 300.ms);
  }

  void _showCreateContestSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateContestSheet(),
    );
  }

  void _showJoinByCodeSheet() {
    _codeController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _JoinByCodeSheet(codeController: _codeController),
    );
  }
}

class _ContestList extends StatelessWidget {
  final String filter;
  const _ContestList({required this.filter});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContestProvider>();

    if (provider.isLoading && provider.contests.isEmpty) {
      return const _ShimmerList();
    }

    final list = filter == 'live'
        ? [...provider.liveContests, ...provider.waitingContests]
        : provider.upcomingContests;

    if (list.isEmpty) {
      return _EmptyState(
        icon: filter == 'live' ? Icons.bolt_rounded : Icons.event_rounded,
        message: filter == 'live'
            ? 'No live contests right now.\nCreate one to start competing!'
            : 'No upcoming contests. Check back later!',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (ctx, i) => _ContestCard(contest: list[i])
          .animate(delay: Duration(milliseconds: 60 * i))
          .fadeIn()
          .slideY(begin: 0.08),
    );
  }
}

class _DiscoverTab extends StatelessWidget {
  static const List<_ContestTypeInfo> _types = [
    _ContestTypeInfo(
      type: ContestType.mcqBattle,
      gradient: [Color(0xFF1538C2), Color(0xFF0F2A9E)],
      icon: Icons.sports_kabaddi_rounded,
      desc: 'Classic MCQ battle. Answer fast, score high.',
    ),
    _ContestTypeInfo(
      type: ContestType.technicalQuiz,
      gradient: [Color(0xFF00897B), Color(0xFF006064)],
      icon: Icons.terminal_rounded,
      desc: 'Tech-focused: Linux, Docker, SQL, DevOps.',
    ),
    _ContestTypeInfo(
      type: ContestType.aptitudeChallenge,
      gradient: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
      icon: Icons.psychology_rounded,
      desc: 'Logical reasoning & aptitude questions.',
    ),
    _ContestTypeInfo(
      type: ContestType.rapidFire,
      gradient: [Color(0xFFF57C00), Color(0xFFE65100)],
      icon: Icons.electric_bolt_rounded,
      desc: '10 seconds per question. Are you fast enough?',
    ),
    _ContestTypeInfo(
      type: ContestType.topicBased,
      gradient: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
      icon: Icons.school_rounded,
      desc: 'Deep dive into a specific subject.',
    ),
    _ContestTypeInfo(
      type: ContestType.aiEnhanced,
      gradient: [Color(0xFFC62828), Color(0xFF7B1FA2)],
      icon: Icons.auto_awesome_rounded,
      desc: 'AI-powered adaptive learning battles.',
    ),
  ];

  const _DiscoverTab();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.88,
      ),
      itemCount: _types.length,
      itemBuilder: (ctx, i) {
        final t = _types[i];
        return _ContestTypeCard(info: t)
            .animate(delay: Duration(milliseconds: 80 * i))
            .fadeIn()
            .scale(begin: const Offset(0.92, 0.92));
      },
    );
  }
}

class _ContestTypeInfo {
  final ContestType type;
  final List<Color> gradient;
  final IconData icon;
  final String desc;
  const _ContestTypeInfo({
    required this.type,
    required this.gradient,
    required this.icon,
    required this.desc,
  });
}

class _ContestTypeCard extends StatelessWidget {
  final _ContestTypeInfo info;
  const _ContestTypeCard({required this.info});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => CreateContestSheet(preselectedType: info.type),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: info.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: info.gradient.first.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(info.icon, color: Colors.white, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              info.type.emoji,
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(height: 4),
            Text(
              info.type.label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              info.desc,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 11,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Row(
              children: [
                Text(
                  'Start',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded,
                    color: Colors.white.withValues(alpha: 0.9), size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContestCard extends StatelessWidget {
  final ContestModel contest;
  const _ContestCard({required this.contest});

  Color get _accentColor {
    switch (contest.type) {
      case ContestType.technicalQuiz:
        return const Color(0xFF00897B);
      case ContestType.rapidFire:
        return AppColors.warning;
      case ContestType.aiEnhanced:
        return const Color(0xFF7B1FA2);
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _accentColor;
    final isLive = contest.isLive ||
        contest.status == ContestStatus.waitingForPlayers;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLive ? color.withValues(alpha: 0.5) : AppColors.border,
          width: isLive ? 1.5 : 1,
        ),
        boxShadow: isLive
            ? [
                BoxShadow(
                    color: color.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 4))
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ContestLobbyScreen(contest: contest),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(contest.type.emoji,
                        style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        contest.title,
                        style: AppTypography.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isLive) _LiveBadge(color: color),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _MetaChip(
                      icon: Icons.category_rounded,
                      label: contest.category,
                      color: AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    _MetaChip(
                      icon: Icons.signal_cellular_alt_rounded,
                      label: contest.difficulty,
                      color: _diffColor(contest.difficulty),
                    ),
                    const SizedBox(width: 8),
                    _MetaChip(
                      icon: Icons.help_outline_rounded,
                      label: '${contest.questionCount}Q',
                      color: AppColors.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.people_alt_rounded,
                        size: 13, color: AppColors.onSurfaceDim),
                    const SizedBox(width: 4),
                    Text(
                      '${contest.currentParticipants}/${contest.maxParticipants}',
                      style: AppTypography.caption,
                    ),
                    const Spacer(),
                    Icon(Icons.star_rounded,
                        size: 13, color: AppColors.warning),
                    const SizedBox(width: 4),
                    Text(
                      '+${contest.xpReward} XP',
                      style: AppTypography.caption.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ContestLobbyScreen(contest: contest),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      isLive ? 'Join Live Battle' : 'Enter Lobby',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _diffColor(String d) {
    switch (d.toLowerCase()) {
      case 'hard':
        return AppColors.error;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }
}

class _LiveBadge extends StatefulWidget {
  final Color color;
  const _LiveBadge({required this.color});

  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.8 + 0.2 * _ctrl.value),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white),
            ),
            const SizedBox(width: 4),
            const Text(
              'LIVE',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MetaChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _JoinByCodeSheet extends StatefulWidget {
  final TextEditingController codeController;
  const _JoinByCodeSheet({required this.codeController});

  @override
  State<_JoinByCodeSheet> createState() => _JoinByCodeSheetState();
}

class _JoinByCodeSheetState extends State<_JoinByCodeSheet> {
  bool _searching = false;
  String? _notFound;

  Future<void> _join() async {
    final code = widget.codeController.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _notFound = 'Enter a valid 6-character code');
      return;
    }
    setState(() {
      _searching = true;
      _notFound = null;
    });
    final contest =
        await context.read<ContestProvider>().findByRoomCode(code);
    if (!mounted) return;
    setState(() => _searching = false);
    if (contest == null) {
      setState(() => _notFound = 'Contest not found. Check your code.');
      return;
    }
    if (contest.hasEnded) {
      setState(() => _notFound = 'This contest has ended.');
      return;
    }
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ContestLobbyScreen(contest: contest)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Join by Code', style: AppTypography.h3),
          const SizedBox(height: 6),
          Text('Enter the 6-character room code to join.',
              style: AppTypography.caption),
          const SizedBox(height: 20),
          TextField(
            controller: widget.codeController,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            decoration: InputDecoration(
              hintText: 'e.g. AB3X7K',
              counterText: '',
              filled: true,
              fillColor: AppColors.scaffold,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              prefixIcon: const Icon(Icons.qr_code_rounded,
                  color: AppColors.primary),
            ),
            style: AppTypography.h3.copyWith(letterSpacing: 4),
            textAlign: TextAlign.center,
          ),
          if (_notFound != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_notFound!,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.error)),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _searching ? null : _join,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _searching
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Join Contest',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShimmerList extends StatelessWidget {
  const _ShimmerList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: AppColors.surfaceLight,
        highlightColor: AppColors.background,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          height: 160,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppColors.onSurfaceDim),
          const SizedBox(height: 12),
          Text(
            message,
            style: AppTypography.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
