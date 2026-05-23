import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/contest_model.dart';
import '../providers/live_quiz_provider.dart';
import 'live_quiz_screen.dart';

/// Contest lobby — shows room code, participants waiting, and countdown to start.
class ContestLobbyScreen extends StatefulWidget {
  final ContestModel contest;
  const ContestLobbyScreen({super.key, required this.contest});

  @override
  State<ContestLobbyScreen> createState() => _ContestLobbyScreenState();
}

class _ContestLobbyScreenState extends State<ContestLobbyScreen> {
  bool _joining = false;

  Future<void> _joinContest() async {
    setState(() => _joining = true);
    final auth = context.read<AuthProvider>();
    final uid = auth.firebaseUser?.uid ?? '';
    final name = auth.currentUserData?.name ?? 'Player';

    if (widget.contest.isFull) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This contest is full.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final provider = context.read<LiveQuizProvider>();
    await provider.initialize(
      contest: widget.contest,
      uid: uid,
      displayName: name,
    );

    if (!mounted) return;
    setState(() => _joining = false);

    if (provider.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error!),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a1, a2) => const LiveQuizScreen(),
        transitionsBuilder: (_, a1, a2, child) =>
            FadeTransition(opacity: a1, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contest = widget.contest;
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    _buildContestCard(contest),
                    const SizedBox(height: 24),
                    _buildRoomCode(contest),
                    const SizedBox(height: 24),
                    _buildRules(contest),
                    const SizedBox(height: 32),
                    _buildJoinButton(contest),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.surface,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          Text('Contest Lobby', style: AppTypography.h4),
          const Spacer(),
          Icon(
            widget.contest.isLive ? Icons.bolt_rounded : Icons.schedule_rounded,
            color: widget.contest.isLive ? AppColors.warning : AppColors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildContestCard(ContestModel contest) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDim],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(contest.type.emoji, style: const TextStyle(fontSize: 36)),
          const SizedBox(height: 12),
          Text(contest.title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(contest.description,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
          const SizedBox(height: 20),
          Row(
            children: [
              _StatPill(
                icon: Icons.help_outline_rounded,
                label: '${contest.questionCount} Questions',
              ),
              const SizedBox(width: 8),
              _StatPill(
                icon: Icons.timer_rounded,
                label: '${contest.secondsPerQuestion}s each',
              ),
              const SizedBox(width: 8),
              _StatPill(
                icon: Icons.star_rounded,
                label: '+${contest.xpReward} XP',
                color: AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.05);
  }

  Widget _buildRoomCode(ContestModel contest) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.qr_code_rounded,
                  size: 16, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 6),
              Text('Room Code', style: AppTypography.labelSmall),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: contest.roomCode));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Room code copied!'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.scaffold,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4), width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    contest.roomCode,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.copy_rounded,
                      size: 18, color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Tap to copy & share with friends',
              style: AppTypography.caption),
        ],
      ),
    ).animate(delay: 200.ms).fadeIn().slideY(begin: 0.05);
  }

  Widget _buildRules(ContestModel contest) {
    final rules = [
      '⚡ ${contest.questionCount} questions, ${contest.secondsPerQuestion}s each',
      '🎯 Answer fast to earn speed bonus points',
      '🔥 Maintain a streak for multiplier bonuses',
      '🏆 Top scorers earn extra XP rewards',
      '⏰ Auto-submit on timeout — answer quickly!',
      '📊 Live leaderboard updates after each answer',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How it works', style: AppTypography.labelLarge),
          const SizedBox(height: 12),
          ...rules.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(r, style: AppTypography.bodySmall),
              )),
        ],
      ),
    ).animate(delay: 300.ms).fadeIn();
  }

  Widget _buildJoinButton(ContestModel contest) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.people_alt_rounded,
                size: 14, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              '${contest.currentParticipants}/${contest.maxParticipants} players',
              style: AppTypography.caption,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _joining ? null : _joinContest,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 18),
            ),
            child: _joining
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.rocket_launch_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        contest.isLive ? 'Join Live Battle' : 'Enter & Ready Up',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.1);
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _StatPill({
    required this.icon,
    required this.label,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
