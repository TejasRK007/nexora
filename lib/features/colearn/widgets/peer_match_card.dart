import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/match_model.dart';
import 'online_indicator.dart';

/// Gradient card showing peer match info with match score ring.
class PeerMatchCard extends StatelessWidget {
  final MatchSuggestion suggestion;
  final VoidCallback? onTap;

  const PeerMatchCard({super.key, required this.suggestion, this.onTap});

  @override
  Widget build(BuildContext context) {
    final initial = suggestion.peerName.isNotEmpty
        ? suggestion.peerName[0].toUpperCase()
        : '?';
    final scoreColor = suggestion.matchScore >= 80
        ? AppColors.success
        : suggestion.matchScore >= 60
            ? AppColors.warning
            : AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.surface, AppColors.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar with online indicator
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: Text(initial, style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  )),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: OnlineIndicator(isOnline: suggestion.peerIsOnline),
                ),
              ],
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(suggestion.peerName, style: AppTypography.labelLarge),
                      ),
                      if (suggestion.peerRating > 0) ...[
                        Icon(Icons.star_rounded, size: 14, color: const Color(0xFFFFB300)),
                        const SizedBox(width: 2),
                        Text(
                          suggestion.peerRating.toStringAsFixed(1),
                          style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Skills they teach you
                  _buildSkillRow('Teaches you', suggestion.theyTeachYou, AppColors.success),
                  const SizedBox(height: 4),
                  _buildSkillRow('Learns from you', suggestion.youTeachThem, AppColors.primary),
                  const SizedBox(height: 6),
                  // Stats row
                  Row(
                    children: [
                      _miniStat('🔥', '${suggestion.peerStreak}'),
                      const SizedBox(width: 10),
                      _miniStat('⚡', '${suggestion.peerXp} XP'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Match score ring
            _buildScoreRing(scoreColor),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 350.ms).slideX(begin: 0.03);
  }

  Widget _buildSkillRow(String label, List<String> skills, Color color) {
    return Row(
      children: [
        Text('$label: ', style: AppTypography.labelSmall.copyWith(fontSize: 9)),
        Expanded(
          child: Text(
            skills.join(', '),
            style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w600, fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _miniStat(String emoji, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 2),
        Text(value, style: AppTypography.labelSmall.copyWith(fontSize: 10)),
      ],
    );
  }

  Widget _buildScoreRing(Color color) {
    return SizedBox(
      width: 50,
      height: 50,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: suggestion.matchScore / 100,
            strokeWidth: 4,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation(color),
          ),
          Text(
            '${suggestion.matchScore}%',
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 11,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
