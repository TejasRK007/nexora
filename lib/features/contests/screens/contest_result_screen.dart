import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/contest_model.dart';

/// Contest result screen shown after the quiz ends.
class ContestResultScreen extends StatelessWidget {
  final List<ContestParticipant> participants;
  final String myUid;
  final int xpEarned;
  final String contestTitle;

  const ContestResultScreen({
    super.key,
    required this.participants,
    required this.myUid,
    required this.xpEarned,
    required this.contestTitle,
  });

  ContestParticipant? get _me {
    try {
      return participants.firstWhere((p) => p.uid == myUid);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    final sorted = List<ContestParticipant>.from(participants)
      ..sort((a, b) => b.score.compareTo(a.score));
    final myRank = sorted.indexWhere((p) => p.uid == myUid) + 1;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              // Trophy + Title
              const SizedBox(height: 12),
              Text(
                myRank == 1
                    ? '🥇 Champion!'
                    : myRank == 2
                        ? '🥈 Runner Up!'
                        : myRank == 3
                            ? '🥉 3rd Place!'
                            : '🏁 Contest Over!',
                style: AppTypography.h1,
                textAlign: TextAlign.center,
              )
                  .animate()
                  .scale(duration: 500.ms, curve: Curves.elasticOut),
              const SizedBox(height: 4),
              Text(contestTitle,
                  style: AppTypography.caption,
                  textAlign: TextAlign.center),
              const SizedBox(height: 28),

              // My result card
              if (me != null) _buildMyCard(me, myRank),
              const SizedBox(height: 24),

              // Podium (top 3)
              if (sorted.length >= 2) _buildPodium(sorted),
              const SizedBox(height: 24),

              // Full leaderboard
              _buildLeaderboard(sorted, myUid),
              const SizedBox(height: 32),

              // Action buttons
              _buildActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyCard(ContestParticipant me, int rank) {
    final accuracy = me.totalAnswered == 0
        ? 0.0
        : me.correctAnswers / me.totalAnswered;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDim],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ResultStat(
                label: 'Score',
                value: '${me.score}',
                icon: Icons.star_rounded,
              ),
              _ResultStat(
                label: 'Rank',
                value: '#$rank',
                icon: Icons.leaderboard_rounded,
              ),
              _ResultStat(
                label: 'XP Earned',
                value: '+$xpEarned',
                icon: Icons.auto_awesome_rounded,
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearPercentIndicator(
            percent: accuracy.clamp(0.0, 1.0),
            lineHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            progressColor: Colors.white,
            barRadius: const Radius.circular(4),
            padding: EdgeInsets.zero,
          ),
          const SizedBox(height: 6),
          Text(
            '${(accuracy * 100).round()}% accuracy  ·  ${me.correctAnswers}/${me.totalAnswered} correct  ·  🔥${me.streak} streak',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.05);
  }

  Widget _buildPodium(List<ContestParticipant> sorted) {
    final top = sorted.take(3).toList();
    final heights = [100.0, 75.0, 60.0];
    final medals = ['🥇', '🥈', '🥉'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text('Podium 🏆', style: AppTypography.labelLarge),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 2nd
              if (top.length >= 2)
                _PodiumItem(
                    participant: top[1],
                    medal: medals[1],
                    height: heights[1],
                    isMe: top[1].uid == myUid),
              const SizedBox(width: 8),
              // 1st
              _PodiumItem(
                  participant: top[0],
                  medal: medals[0],
                  height: heights[0],
                  isMe: top[0].uid == myUid),
              const SizedBox(width: 8),
              // 3rd
              if (top.length >= 3)
                _PodiumItem(
                    participant: top[2],
                    medal: medals[2],
                    height: heights[2],
                    isMe: top[2].uid == myUid),
            ],
          ),
        ],
      ),
    ).animate(delay: 300.ms).fadeIn();
  }

  Widget _buildLeaderboard(
      List<ContestParticipant> sorted, String myUid) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Full Rankings', style: AppTypography.labelLarge),
          ),
          ...sorted.asMap().entries.map((e) {
            final rank = e.key + 1;
            final p = e.value;
            final isMe = p.uid == myUid;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isMe
                    ? AppColors.primaryMuted
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isMe
                    ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
                    : null,
              ),
              child: Row(
                children: [
                  Text(
                    rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '#$rank',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p.displayName + (isMe ? ' (You)' : ''),
                      style: AppTypography.labelMedium.copyWith(
                        color: isMe
                            ? AppColors.primary
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    '${p.score}',
                    style: AppTypography.labelLarge.copyWith(
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${p.correctAnswers}/${p.totalAnswered}',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            )
                .animate(
                    delay: Duration(milliseconds: 50 * rank))
                .fadeIn()
                .slideX(begin: 0.05);
          }),
          const SizedBox(height: 8),
        ],
      ),
    ).animate(delay: 500.ms).fadeIn();
  }

  Widget _buildActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                Navigator.popUntil(context, (r) => r.isFirst),
            icon: const Icon(Icons.home_rounded, size: 18),
            label: const Text('Home'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.replay_rounded, size: 18),
            label: const Text('Play Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    ).animate(delay: 700.ms).fadeIn().slideY(begin: 0.1);
  }
}

class _ResultStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _ResultStat(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800)),
        Text(label,
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7), fontSize: 11)),
      ],
    );
  }
}

class _PodiumItem extends StatelessWidget {
  final ContestParticipant participant;
  final String medal;
  final double height;
  final bool isMe;
  const _PodiumItem({
    required this.participant,
    required this.medal,
    required this.height,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final initial = participant.displayName.isNotEmpty
        ? participant.displayName[0].toUpperCase()
        : '?';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(medal, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        CircleAvatar(
          radius: 22,
          backgroundColor:
              isMe ? AppColors.primary : AppColors.surfaceLight,
          child: Text(
            initial,
            style: TextStyle(
              color: isMe ? Colors.white : AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 72,
          child: Text(
            participant.displayName,
            style: AppTypography.labelSmall.copyWith(fontSize: 10),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 64,
          height: height,
          decoration: BoxDecoration(
            color: isMe
                ? AppColors.primary
                : AppColors.surfaceLight,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Center(
            child: Text(
              '${participant.score}',
              style: TextStyle(
                color: isMe ? Colors.white : AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
