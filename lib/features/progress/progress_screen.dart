import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../navigation/app_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';
import '../../shared/models/subject_model.dart';
import '../../shared/widgets/nexora_card.dart';
import '../analytics/models/activity_insight_scores.dart';
import '../analytics/models/student_analytics_model.dart';
import '../analytics/providers/analytics_provider.dart';

/// Progress — enrolled subject mastery, live improvement focus, and activity-driven badges.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid == null) return;
      final analytics = context.read<AnalyticsProvider>();
      unawaited(analytics.refreshAggregate(uid));
      analytics.listenUserDoc(uid);
    });
  }

  static bool _subjectMatchesEnrollment(SubjectModel s, List<String> enrolled) {
    if (enrolled.isEmpty) return false;
    final sn = s.name.trim().toLowerCase();
    final sid = s.id.trim().toLowerCase();
    for (final e in enrolled) {
      final t = e.trim().toLowerCase();
      if (t.isEmpty) continue;
      if (t == sn || t == sid) return true;
    }
    return false;
  }

  static List<double> _weeklyHoursFromUser(Map<String, dynamic> userData) {
    final raw = userData['weeklyStudyHours'];
    if (raw is! List || raw.length < 7) {
      return List<double>.filled(7, 0);
    }
    return List<double>.generate(
      7,
      (i) => ((raw[i] as num?)?.toDouble() ?? 0).clamp(0, 24),
    );
  }

  static List<double> _heatmapHours(
    StudentAnalyticsAggregate? agg,
    List<double> fallbackWeekly,
  ) {
    final wd = agg?.performanceSummary.weekdayActivity ?? const <int>[];
    if (wd.length >= 7) {
      return List<double>.generate(
        7,
        (i) => wd[i].clamp(0, 24).toDouble(),
      );
    }
    return fallbackWeekly;
  }

  static bool _hasPerfectQuiz(StudentAnalyticsAggregate? a) {
    if (a == null) return false;
    for (final r in a.recentQuizRows) {
      final sc = (r['score'] as num?)?.toInt() ?? 0;
      final tot = (r['total'] as num?)?.toInt() ?? 0;
      if (tot > 0 && sc >= tot) return true;
    }
    return false;
  }

  static bool _anySubjectMasteryAtLeast(
    Iterable<SubjectModel> subjects,
    double threshold,
  ) {
    for (final s in subjects) {
      if (s.masteryScore >= threshold) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        body: const Center(child: Text('Please log in to view progress')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: context.read<DataProvider>().getUserStream(uid),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting &&
                !userSnap.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            final userData =
                userSnap.data?.data() as Map<String, dynamic>? ?? {};
            final enrolled = List<String>.from(
              userData['selectedSubjects'] ?? [],
            )
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();

            final weeklyFallback = _weeklyHoursFromUser(userData);

            return Consumer<AnalyticsProvider>(
              builder: (context, analytics, _) {
                final agg = analytics.aggregate;
                final hours = _heatmapHours(agg, weeklyFallback);
                final maxH = hours.fold<double>(
                  0.1,
                  (a, b) => b > a ? b : a,
                );

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Text('Progress', style: AppTypography.h1)
                          .animate()
                          .fadeIn(duration: 400.ms),
                      const SizedBox(height: 4),
                      Text(
                        'Track your learning journey',
                        style: AppTypography.caption,
                      ),
                      const SizedBox(height: 16),
                      _buildAnalyticsCta(context, agg),
                      const SizedBox(height: 18),
                      _buildImprovementCard(
                        context,
                        agg,
                        analytics.loadingAggregate,
                      ),
                      const SizedBox(height: 18),
                      _buildMasterySection(context, enrolled),
                      const SizedBox(height: 18),
                      _buildWeeklyHeatmap(hours, maxH),
                      const SizedBox(height: 18),
                      _buildBadges(context, agg, enrolled),
                      const SizedBox(height: 32),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildAnalyticsCta(
    BuildContext context,
    StudentAnalyticsAggregate? agg,
  ) {
    final live = agg != null
        ? ActivityInsightScores.fromAggregate(agg)
        : null;

    return GestureDetector(
      onTap: () =>
          Navigator.pushNamed(context, AppRouter.analyticsDashboard),
      child: NexoraCard(
        padding: const EdgeInsets.all(18),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.18),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.insights_rounded,
                      color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI learning analytics',
                        style: AppTypography.h3.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Live confidence, consistency, and concepts from your quizzes, Adaptive Challenge, and assessments.',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded,
                    size: 16, color: AppColors.onSurfaceVariant),
              ],
            ),
            if (live != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  _miniRingLabel('Conf.', live.confidence),
                  const SizedBox(width: 12),
                  _miniRingLabel('Consist.', live.consistency),
                  const SizedBox(width: 12),
                  _miniRingLabel('Concepts', live.concepts),
                  const Spacer(),
                  Text(
                    '${agg!.quizAttempts} quizzes · ${agg.adaptiveSessionCount} adaptive',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ],
          ],
        ),
      ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.04),
    );
  }

  Widget _miniRingLabel(String label, int value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption),
        Text(
          '$value',
          style: AppTypography.labelMedium
              .copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildImprovementCard(
    BuildContext context,
    StudentAnalyticsAggregate? agg,
    bool loading,
  ) {
    final headline = agg?.improvementHeadline.isNotEmpty == true
        ? agg!.improvementHeadline
        : 'Area of improvement';
    final subtitle = agg?.improvementSubtitle.isNotEmpty == true
        ? agg!.improvementSubtitle
        : loading
            ? 'Syncing your latest quiz, contest, and Adaptive Challenge data…'
            : 'Complete a quiz or Adaptive session — Nexora will suggest where to focus next based on accuracy and XP.';

    return NexoraCard(
      padding: const EdgeInsets.all(22),
      gradient: LinearGradient(
        colors: [
          AppColors.warning.withValues(alpha: 0.12),
          AppColors.surface,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Center(
              child: Icon(Icons.flag_rounded,
                  color: AppColors.warning, size: 30),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: AppTypography.h3.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(height: 1.35),
                ),
                if (agg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Quiz avg ${(agg.avgQuizAccuracy * 100).round()}% · '
                    'Adaptive ${(agg.avgAdaptiveAccuracy * 100).round()}% · '
                    'Contests ${(agg.avgContestAccuracy * 100).round()}% · '
                    'XP ${agg.totalXp}',
                    style: AppTypography.caption,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ).animate(delay: 80.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildMasterySection(BuildContext context, List<String> enrolled) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SUBJECT MASTERY (ENROLLED)', style: AppTypography.labelLarge),
        const SizedBox(height: 6),
        Text(
          'Only subjects you selected during onboarding.',
          style: AppTypography.caption,
        ),
        const SizedBox(height: 14),
        if (enrolled.isEmpty)
          NexoraCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              'No enrolled subjects yet. Choose your subjects in Path to unlock mastery tracking.',
              style: AppTypography.bodySmall,
            ),
          )
        else
          StreamBuilder<List<SubjectModel>>(
            stream: context.read<DataProvider>().getSubjectsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              final all = snapshot.data ?? [];
              final subjects = all
                  .where((s) => _subjectMatchesEnrollment(s, enrolled))
                  .toList();
              if (subjects.isEmpty) {
                return NexoraCard(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Your enrolled labels do not match the subject catalog yet. '
                    'They will appear here once names align with catalog subjects.',
                    style: AppTypography.bodySmall,
                  ),
                );
              }

              return Column(
                children: subjects.asMap().entries.map((e) {
                  final s = e.value;
                  final colors = [
                    AppColors.primary,
                    AppColors.success,
                    AppColors.info,
                    AppColors.warning,
                    AppColors.error,
                  ];
                  final color = colors[e.key % colors.length];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: NexoraCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child:
                                    Text(s.name, style: AppTypography.labelLarge)),
                            Text(
                              '${(s.masteryScore * 100).round()}%',
                              style: AppTypography.labelMedium.copyWith(color: color),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: s.masteryScore.clamp(0, 1),
                              backgroundColor: AppColors.surfaceVariant,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(color),
                              minHeight: 8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${s.completedLessons}/${s.totalLessons} lessons · ${s.studyMinutes} min studied',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ).animate(delay: Duration(milliseconds: 200 + e.key * 80)).fadeIn(duration: 300.ms).slideX(begin: 0.05, end: 0),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _buildWeeklyHeatmap(List<double> hours, double maxH) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final total = hours.fold<double>(0, (a, b) => a + b);
    final avg = hours.isEmpty ? 0.0 : total / 7.0;

    return NexoraCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('WEEKLY STUDY TIME', style: AppTypography.labelLarge),
          const SizedBox(height: 6),
          Text(
            'Pulled from your profile weekly hours (updates as you learn).',
            style: AppTypography.caption,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final h = hours[i];
              final intensity = maxH > 0 ? (h / maxH).clamp(0.0, 1.0) : 0.0;
              return Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(
                        alpha: (0.12 + 0.78 * intensity).clamp(0.12, 0.95),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        h >= 10 ? '${h.round()}h' : '${h.toStringAsFixed(1)}h',
                        style: AppTypography.labelSmall.copyWith(
                          color: intensity > 0.45
                              ? AppColors.onPrimary
                              : AppColors.onSurface,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(days[i], style: AppTypography.labelSmall),
                ],
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${total.toStringAsFixed(1)} h',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.primary,
                ),
              ),
              Text(
                'Avg: ${avg.toStringAsFixed(1)} h/day',
                style: AppTypography.caption,
              ),
            ],
          ),
        ],
      ),
    ).animate(delay: 400.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildBadges(
    BuildContext context,
    StudentAnalyticsAggregate? agg,
    List<String> enrolled,
  ) {
    final streak = agg?.streakDays ?? 0;
    final quizN = agg?.quizAttempts ?? 0;
    final perfect = _hasPerfectQuiz(agg);
    final adaptiveN = agg?.adaptiveSessionCount ?? 0;
    final contestN = agg?.contestSessions ?? 0;

    final badges = [
      (
        icon: '🏆',
        name: 'First Quiz',
        desc: 'Complete your first quiz',
        earned: quizN >= 1,
      ),
      (
        icon: '🔥',
        name: '7-Day Streak',
        desc: 'Study 7 days in a row',
        earned: streak >= 7,
      ),
      (
        icon: '⭐',
        name: 'Perfect Score',
        desc: '100% on a graded quiz',
        earned: perfect,
      ),
      (
        icon: '🎯',
        name: 'On Target',
        desc: '70%+ mastery on an enrolled subject',
        earned: false,
      ),
      (
        icon: '⚡',
        name: 'Adaptive regular',
        desc: '5+ Adaptive Challenge sessions',
        earned: adaptiveN >= 5,
      ),
      (
        icon: '🎪',
        name: 'Contest starter',
        desc: 'Join 3+ live contests',
        earned: contestN >= 3,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('BADGES & ACHIEVEMENTS', style: AppTypography.labelLarge),
        const SizedBox(height: 6),
        Text(
          'Status updates from your analytics aggregate.',
          style: AppTypography.caption,
        ),
        const SizedBox(height: 14),
        StreamBuilder<List<SubjectModel>>(
          stream: context.read<DataProvider>().getSubjectsStream(),
          builder: (context, snap) {
            final subjects = (snap.data ?? [])
                .where((s) => _subjectMatchesEnrollment(s, enrolled))
                .toList();
            final onTarget =
                _anySubjectMasteryAtLeast(subjects, 0.7) ||
                    (agg?.performanceSummary.subjectAccuracy.values
                            .any((v) => v >= 0.7) ==
                        true);

            final resolved = badges
                .map((b) {
                  if (b.name == 'On Target') {
                    return (
                      icon: b.icon,
                      name: b.name,
                      desc: b.desc,
                      earned: onTarget,
                    );
                  }
                  return b;
                })
                .toList();

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: resolved.length,
              itemBuilder: (context, i) {
                final b = resolved[i];
                return NexoraCard(
                  padding: const EdgeInsets.all(12),
                  color: b.earned ? AppColors.surface : AppColors.surfaceLight,
                  border: Border.all(
                    color: b.earned
                        ? AppColors.primary.withValues(alpha: 0.4)
                        : AppColors.border,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        b.icon,
                        style: TextStyle(
                          fontSize: 28,
                          color: b.earned
                              ? null
                              : AppColors.onSurfaceDim.withValues(alpha: 0.4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        b.name,
                        style: AppTypography.labelSmall.copyWith(
                          color: b.earned
                              ? AppColors.onSurface
                              : AppColors.onSurfaceDim,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ).animate(delay: Duration(milliseconds: 500 + i * 80)).fadeIn(duration: 300.ms).scale(
                      begin: const Offset(0.9, 0.9),
                      end: const Offset(1, 1),
                    );
              },
            );
          },
        ),
      ],
    );
  }
}
