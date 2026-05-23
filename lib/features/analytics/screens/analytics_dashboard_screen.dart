import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';

import '../../../core/config/api_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/activity_insight_scores.dart';
import '../models/ai_analysis_model.dart';
import '../models/student_analytics_model.dart';
import '../providers/analytics_provider.dart';
import '../widgets/analytics_bullet_section.dart';
import '../widgets/analytics_loading_skeleton.dart';
import '../widgets/analytics_subject_bar_chart.dart';
import '../widgets/analytics_trend_line_chart.dart';
import '../widgets/analytics_weekday_heatmap.dart';

/// AI-powered learning analytics dashboard (Gemini + Firestore).
///
/// Future: predictive analytics, career guidance, burnout signals — keep UI modular.
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) return;
    final p = context.read<AnalyticsProvider>();
    p.listenUserDoc(uid);
    await p.refreshAll(uid);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().firebaseUser?.uid;
    final provider = context.watch<AnalyticsProvider>();

    if (uid == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          title: Text('Learning analytics', style: AppTypography.h4),
        ),
        body: const Center(child: Text('Please sign in to view analytics.')),
      );
    }

    final agg = provider.aggregate;
    final ai = provider.insights;
    final narrative = ai ??
        (agg != null ? AiLearningInsights.fromAggregateHeuristic(agg) : null);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Learning analytics', style: AppTypography.h4),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: provider.loadingAggregate || provider.loadingAi
                ? null
                : () => context.read<AnalyticsProvider>().refreshAll(uid),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: (provider.loadingAggregate && agg == null)
          ? const AnalyticsLoadingSkeleton()
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  context.read<AnalyticsProvider>().refreshAll(uid),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  if (!ApiConfig.isGeminiConfigured)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Material(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.key_off_rounded,
                                  color: AppColors.warning, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Gemini AI is not configured. Run with '
                                  '--dart-define=GEMINI_API_KEY=your_key for full insights. '
                                  'TODO: Move Gemini calls to Firebase Cloud Functions in production.',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.onSurface,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (provider.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Material(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  color: AppColors.error),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  provider.error!,
                                  style: AppTypography.bodySmall
                                      .copyWith(color: AppColors.error),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (agg != null) _buildHeader(context, agg, narrative),
                  if (provider.loadingAi)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  if (agg != null) ...[
                    const SizedBox(height: 8),
                    _buildLiveScores(agg),
                    const SizedBox(height: 6),
                    Text(
                      'Confidence, consistency, and concepts refresh from your latest quizzes, Adaptive runs, and TeachBack.',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 16),
                    if (narrative != null)
                      _topicFocusSection(narrative, agg),
                    const SizedBox(height: 16),
                    if (narrative != null) _buildAiSummary(narrative),
                    const SizedBox(height: 20),
                    if (narrative != null) ...[
                      AnalyticsBulletSection(
                        title: 'Strengths',
                        icon: Icons.trending_up_rounded,
                        accent: AppColors.success,
                        items: narrative.strengths,
                      ),
                      const SizedBox(height: 12),
                      AnalyticsBulletSection(
                        title: 'Growth areas',
                        icon: Icons.flag_rounded,
                        accent: AppColors.warning,
                        items: [
                          ...narrative.weaknesses,
                          ...narrative.improvementAreas,
                        ],
                      ),
                      const SizedBox(height: 12),
                      AnalyticsBulletSection(
                        title: 'Study recommendations',
                        icon: Icons.auto_awesome_rounded,
                        accent: AppColors.primary,
                        items: narrative.studyRecommendations,
                      ),
                      const SizedBox(height: 12),
                      AnalyticsBulletSection(
                        title: 'Revision roadmap',
                        icon: Icons.route_rounded,
                        accent: AppColors.primaryDim,
                        items: [
                          ...narrative.revisionSuggestions,
                          ...narrative.roadmap,
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('Performance data', style: AppTypography.labelLarge),
                    const SizedBox(height: 10),
                    AnalyticsTrendLineChart(
                        summary: agg.performanceSummary),
                    const SizedBox(height: 16),
                    AnalyticsSubjectBarChart(
                        summary: agg.performanceSummary),
                    const SizedBox(height: 16),
                    AnalyticsWeekdayHeatmap(summary: agg.performanceSummary),
                    const SizedBox(height: 20),
                    _rawStatsGrid(agg),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    StudentAnalyticsAggregate agg,
    AiLearningInsights? narrative,
  ) {
    final fmt = DateFormat.MMMd().add_jm().format(agg.aggregatedAt);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.2),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nexora intelligence', style: AppTypography.caption),
          const SizedBox(height: 4),
          Text(
            narrative?.overallLevel ?? 'Your learning profile',
            style: AppTypography.h2,
          ),
          const SizedBox(height: 6),
          Text(
            'Mastery: ${narrative?.masteryLevel ?? '—'} · Style: ${narrative != null && narrative.learningStyle.isNotEmpty ? narrative.learningStyle : '—'}',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 8),
          Text('Updated $fmt', style: AppTypography.caption),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _miniStat('XP', '${agg.totalXp}', Icons.star_rounded),
              _miniStat('Streak', '${agg.streakDays}d', Icons.local_fire_department_rounded),
              _miniStat('Sessions', '${agg.quizAttempts}', Icons.quiz_rounded),
              _miniStat('TeachBack', '${agg.teachbackSessions}', Icons.mic_rounded),
              _miniStat('Contests', '${agg.contestSessions}', Icons.emoji_events_rounded),
              _miniStat('AI chats', '${agg.tutorChatSessions}', Icons.smart_toy_outlined),
              _miniStat('LB XP', '${agg.leaderboardTotalXp}', Icons.military_tech_rounded),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.04);
  }

  Widget _topicFocusSection(
    AiLearningInsights narrative,
    StudentAnalyticsAggregate agg,
  ) {
    final strong = agg.inferredStrongTopics.isNotEmpty
        ? agg.inferredStrongTopics
        : narrative.strongTopics;
    final weak = agg.inferredWeakTopics.isNotEmpty
        ? agg.inferredWeakTopics
        : narrative.weakTopics;
    if (strong.isEmpty && weak.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Topic focus (live)', style: AppTypography.labelLarge),
        const SizedBox(height: 8),
        if (strong.isNotEmpty) ...[
          Text('Strong', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: strong
                .map((t) => Chip(
                      label: Text(t, style: AppTypography.labelSmall),
                      backgroundColor:
                          AppColors.success.withValues(alpha: 0.12),
                      side: BorderSide(
                          color: AppColors.success.withValues(alpha: 0.35)),
                      visualDensity: VisualDensity.compact,
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
        ],
        if (weak.isNotEmpty) ...[
          Text('Needs reinforcement', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: weak
                .map((t) => Chip(
                      label: Text(t, style: AppTypography.labelSmall),
                      backgroundColor: AppColors.error.withValues(alpha: 0.08),
                      side: BorderSide(
                          color: AppColors.error.withValues(alpha: 0.35)),
                      visualDensity: VisualDensity.compact,
                    ))
                .toList(),
          ),
        ],
      ],
    ).animate().fadeIn(delay: 120.ms);
  }

  Widget _miniStat(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.scaffold,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text('$label ', style: AppTypography.caption),
          Text(value, style: AppTypography.labelMedium),
        ],
      ),
    );
  }

  Widget _buildLiveScores(StudentAnalyticsAggregate agg) {
    final live = ActivityInsightScores.fromAggregate(agg);
    Widget ring(String label, int value, Color color) {
      final p = (value / 100).clamp(0.0, 1.0);
      return Column(
        children: [
          CircularPercentIndicator(
            radius: 44,
            lineWidth: 7,
            percent: p,
            progressColor: color,
            backgroundColor: AppColors.surfaceLight,
            circularStrokeCap: CircularStrokeCap.round,
            center: Text(
              '$value',
              style: AppTypography.labelLarge.copyWith(fontSize: 16),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: AppTypography.caption),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ring('Confidence', live.confidence, AppColors.primary),
        ring('Consistency', live.consistency, AppColors.warning),
        ring('Concepts', live.concepts, AppColors.success),
      ],
    ).animate().fadeIn(delay: 100.ms);
  }

  Widget _buildAiSummary(AiLearningInsights ai) {
    if (ai.aiSummary.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        ai.aiSummary,
        style: AppTypography.bodyMedium.copyWith(height: 1.45),
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _rawStatsGrid(StudentAnalyticsAggregate agg) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        _statTile('Quiz accuracy', '${(agg.avgQuizAccuracy * 100).round()}%'),
        _statTile(
            'Adaptive accuracy', '${(agg.avgAdaptiveAccuracy * 100).round()}%'),
        _statTile('Adaptive sessions', '${agg.adaptiveSessionCount}'),
        _statTile('TeachBack conceptual', '${agg.avgTeachbackConceptual.round()}'),
        _statTile('TeachBack clarity', '${agg.avgTeachbackClarity.round()}'),
        _statTile('Contest accuracy', '${(agg.avgContestAccuracy * 100).round()}%'),
        _statTile('Study hours (est.)', '${agg.estimatedStudyHours}'),
        _statTile('Reviva concepts', '${agg.revivaConceptCount}'),
        _statTile('AI tutor sessions', '${agg.tutorChatSessions}'),
        _statTile('Leaderboard XP', '${agg.leaderboardTotalXp}'),
      ],
    );
  }

  Widget _statTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 4),
          Text(value, style: AppTypography.labelLarge),
        ],
      ),
    );
  }
}
