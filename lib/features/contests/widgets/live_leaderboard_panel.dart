import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/contest_model.dart';

/// Realtime leaderboard panel used inside the live quiz screen.
class LiveLeaderboardPanel extends StatelessWidget {
  final List<ContestParticipant> participants;
  final String myUid;

  const LiveLeaderboardPanel({
    super.key,
    required this.participants,
    required this.myUid,
  });

  @override
  Widget build(BuildContext context) {
    if (participants.isEmpty) {
      return Center(
        child: Text('No participants yet', style: AppTypography.caption),
      );
    }

    // Sort by score desc
    final sorted = List<ContestParticipant>.from(participants)
      ..sort((a, b) => b.score.compareTo(a.score));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.leaderboard_rounded,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('Live Rankings', style: AppTypography.h4),
              const Spacer(),
              Text('${sorted.length} players',
                  style: AppTypography.caption),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            physics: const BouncingScrollPhysics(),
            itemCount: sorted.length,
            itemBuilder: (ctx, i) {
              final p = sorted[i];
              final rank = i + 1;
              final isMe = p.uid == myUid;

              return _LeaderboardRow(
                rank: rank,
                participant: p,
                isMe: isMe,
              )
                  .animate(
                    key: ValueKey('${p.uid}_${p.score}'),
                    delay: Duration(milliseconds: 40 * i),
                  )
                  .fadeIn()
                  .slideX(begin: 0.1);
            },
          ),
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final ContestParticipant participant;
  final bool isMe;

  const _LeaderboardRow({
    required this.rank,
    required this.participant,
    required this.isMe,
  });

  String get _rankLabel {
    if (rank == 1) return '🥇';
    if (rank == 2) return '🥈';
    if (rank == 3) return '🥉';
    return '#$rank';
  }

  @override
  Widget build(BuildContext context) {
    final initial = participant.displayName.isNotEmpty
        ? participant.displayName[0].toUpperCase()
        : '?';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primaryMuted : AppColors.scaffold,
        borderRadius: BorderRadius.circular(12),
        border: isMe
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
            : Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 32,
            child: Text(
              _rankLabel,
              style: TextStyle(
                fontSize: rank <= 3 ? 16 : 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 8),

          // Avatar
          CircleAvatar(
            radius: 16,
            backgroundColor:
                isMe ? AppColors.primary : AppColors.surfaceLight,
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isMe ? Colors.white : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant.displayName + (isMe ? ' ★' : ''),
                  style: AppTypography.labelSmall.copyWith(
                    color: isMe ? AppColors.primary : AppColors.onSurface,
                    fontWeight: isMe ? FontWeight.w700 : FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (participant.streak > 1)
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 11, color: AppColors.warning),
                      const SizedBox(width: 2),
                      Text(
                        '${participant.streak} streak',
                        style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // Score
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${participant.score}',
                style: AppTypography.labelLarge.copyWith(
                  color: isMe ? AppColors.primary : AppColors.onSurface,
                  fontSize: 16,
                ),
              ),
              Text(
                '${participant.correctAnswers}/${participant.totalAnswered} ✓',
                style: AppTypography.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
