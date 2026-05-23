import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/contest_gamification.dart';
import '../providers/leaderboard_provider.dart';

/// Full-screen realtime global XP leaderboard.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardProvider? _leaderboard;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _leaderboard ??= context.read<LeaderboardProvider>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _leaderboard?.listenGlobal();
    });
  }

  @override
  void dispose() {
    _leaderboard?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lb = context.watch<LeaderboardProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Leaderboard', style: AppTypography.h4),
      ),
      body: _body(lb),
    );
  }

  Widget _body(LeaderboardProvider lb) {
    if (lb.isLoading && lb.rows.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 8,
        itemBuilder: (_, __) => Shimmer.fromColors(
          baseColor: AppColors.surfaceLight,
          highlightColor: AppColors.background,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    if (lb.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text(lb.error!, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    if (lb.rows.isEmpty) {
      return Center(
        child: Text(
          'No rankings yet. Play a contest to earn XP!',
          style: AppTypography.bodyMedium,
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: lb.rows.length,
      itemBuilder: (ctx, i) {
        final row = lb.rows[i];
        final name = row['displayName']?.toString() ?? 'Player';
        final xp = (row['totalXp'] as num?)?.toInt() ?? 0;
        final played = (row['contestsPlayed'] as num?)?.toInt() ?? 0;
        final rank = i + 1;
        final league = ContestGamification.leagueFromTotalXp(xp);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: rank <= 3
                  ? [
                      AppColors.primary.withValues(alpha: 0.22),
                      AppColors.surface,
                    ]
                  : [AppColors.surface, AppColors.surface],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: rank <= 3
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '#$rank',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryMuted,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTypography.labelMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$league · $played contests',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$xp XP',
                    style: AppTypography.labelLarge
                        .copyWith(color: AppColors.primary),
                  ),
                  Text(
                    'season 1',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
            .animate(delay: Duration(milliseconds: 30 * i))
            .fadeIn()
            .slideX(begin: 0.04);
      },
    );
  }
}
