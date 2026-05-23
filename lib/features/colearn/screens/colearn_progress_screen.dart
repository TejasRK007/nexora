import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/nexora_card.dart';
import '../../../providers/auth_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/skill_provider.dart';

/// Progress dashboard with stats, charts, and gamification.
class ColearnProgressScreen extends StatefulWidget {
  const ColearnProgressScreen({super.key});

  @override
  State<ColearnProgressScreen> createState() => _ColearnProgressScreenState();
}

class _ColearnProgressScreenState extends State<ColearnProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid != null) {
        context.read<ProgressProvider>().listenToProgress(uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>();
    final profile = context.watch<SkillProvider>().profile;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        title: Text('Colearn Progress', style: AppTypography.h3),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatsGrid(progress, profile),
            const SizedBox(height: 24),
            _buildLearningChart(progress),
            const SizedBox(height: 24),
            _buildBadges(progress),
            const SizedBox(height: 24),
            _buildSkillMastery(profile),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(ProgressProvider progress, _) {
    final stats = [
      _StatData('📖', '${progress.totalLearningMinutes}', 'Learning\nMinutes', AppColors.primary),
      _StatData('🤝', '${progress.completedExchangeCount}', 'Exchanges\nCompleted', AppColors.success),
      _StatData('⭐', progress.averageRating.toStringAsFixed(1), 'Avg\nRating', const Color(0xFFFFB300)),
      _StatData('📝', '${progress.reviews.length}', 'Reviews\nReceived', AppColors.info),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: stats.asMap().entries.map((e) {
        final s = e.value;
        return NexoraCard(
          gradient: LinearGradient(
            colors: [s.color.withValues(alpha: 0.08), AppColors.surface],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(s.emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 4),
              Text(s.value, style: AppTypography.h2.copyWith(color: s.color)),
              Text(s.label, style: AppTypography.labelSmall, textAlign: TextAlign.center),
            ],
          ),
        ).animate(delay: Duration(milliseconds: 100 * e.key)).fadeIn().slideY(begin: 0.1);
      }).toList(),
    );
  }

  Widget _buildLearningChart(ProgressProvider progress) {
    // Aggregate last 7 sessions' durations for the chart
    final recent = progress.completedSessions.take(7).toList().reversed.toList();
    final spots = recent.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.durationMinutes.toDouble());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Learning Activity', style: AppTypography.h4),
        const SizedBox(height: 12),
        NexoraCard(
          child: SizedBox(
            height: 180,
            child: spots.length < 2
                ? Center(
                    child: Text('Complete more sessions to see trends', style: AppTypography.caption),
                  )
                : LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: AppColors.primary,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                              radius: 4,
                              color: AppColors.primary,
                              strokeWidth: 2,
                              strokeColor: Colors.white,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withValues(alpha: 0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms, duration: 400.ms);
  }

  Widget _buildBadges(ProgressProvider progress) {
    final badges = <_BadgeData>[
      if (progress.completedExchangeCount >= 1)
        _BadgeData('🏅', 'First Exchange', 'Completed your first skill exchange'),
      if (progress.completedExchangeCount >= 5)
        _BadgeData('🏆', 'Exchange Pro', 'Completed 5 exchanges'),
      if (progress.totalLearningMinutes >= 60)
        _BadgeData('⏱️', 'Hour Scholar', 'Spent 1+ hour learning'),
      if (progress.averageRating >= 4.0)
        _BadgeData('⭐', 'Top Rated', 'Average rating above 4.0'),
      if (progress.completedExchangeCount >= 10)
        _BadgeData('💎', 'Exchange Master', 'Completed 10 exchanges'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Badges', style: AppTypography.h4),
        const SizedBox(height: 12),
        if (badges.isEmpty)
          NexoraCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Complete exchanges to earn badges!', style: AppTypography.caption),
              ),
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: badges.map((b) => Tooltip(
              message: b.description,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(b.emoji, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 6),
                    Text(b.title, style: AppTypography.labelMedium.copyWith(color: AppColors.primary)),
                  ],
                ),
              ),
            )).toList(),
          ),
      ],
    ).animate().fadeIn(delay: 400.ms, duration: 400.ms);
  }

  Widget _buildSkillMastery(profile) {
    if (profile == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Skill Mastery', style: AppTypography.h4),
        const SizedBox(height: 12),
        ...profile.knownSkills.map<Widget>((skill) {
          final masteryPercent = (skill.proficiency.index + 1) / 4.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: NexoraCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(skill.skillName, style: AppTypography.labelMedium),
                      const Spacer(),
                      Text(skill.proficiency.label, style: AppTypography.caption.copyWith(color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: masteryPercent,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ],
    ).animate().fadeIn(delay: 500.ms, duration: 400.ms);
  }
}

class _StatData {
  final String emoji;
  final String value;
  final String label;
  final Color color;
  const _StatData(this.emoji, this.value, this.label, this.color);
}

class _BadgeData {
  final String emoji;
  final String title;
  final String description;
  const _BadgeData(this.emoji, this.title, this.description);
}
