import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../../../shared/models/question_model.dart';
import '../../../shared/widgets/nexora_button.dart';
import '../../../shared/widgets/nexora_card.dart';
import 'models/adaptive_topic_catalog.dart';
import 'models/mastery_tier.dart';
import 'models/tier_report_summary.dart';
import 'providers/adaptive_progress_provider.dart';
import 'providers/adaptive_quiz_provider.dart';
import 'providers/mastery_provider.dart';

/// Immersive adaptive quiz — dynamic difficulty, mastery, confidence, and feedback.
class AdaptiveQuizSessionScreen extends StatefulWidget {
  const AdaptiveQuizSessionScreen({super.key, required this.topicId});

  final String topicId;

  @override
  State<AdaptiveQuizSessionScreen> createState() =>
      _AdaptiveQuizSessionScreenState();
}

class _AdaptiveQuizSessionScreenState extends State<AdaptiveQuizSessionScreen> {
  int? _selectedOption;
  bool _showExplanation = false;
  bool _bootError = false;
  DateTime? _questionStart;
  int? _answerLatencyMs;
  String? _trackedQuestionId;

  AdaptiveTopicEntry? get _topic => AdaptiveTopicCatalog.byId(widget.topicId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final topic = _topic;
    if (topic == null) {
      setState(() => _bootError = true);
      return;
    }
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? 'anonymous';
    if (!mounted) return;
    context.read<MasteryProvider>().watchTopic(uid: uid, topicId: topic.id);
    context.read<AdaptiveProgressProvider>().listen(uid);
    await context.read<AdaptiveQuizProvider>().startSession(
      uid: uid,
      topic: topic,
    );
  }

  Color _difficultyColor(QuestionDifficulty d) {
    switch (d) {
      case QuestionDifficulty.easy:
        return AppColors.success;
      case QuestionDifficulty.medium:
        return AppColors.warning;
      case QuestionDifficulty.hard:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = _topic;
    if (_bootError || topic == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(title: const Text('Topic')),
        body: const Center(
          child: Text('Unknown topic. Go back and pick another.'),
        ),
      );
    }

    return Consumer<AdaptiveQuizProvider>(
      builder: (context, quiz, _) {
        if (quiz.isLoading) {
          return const Scaffold(
            backgroundColor: AppColors.scaffold,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        if (quiz.errorMessage != null) {
          return Scaffold(
            backgroundColor: AppColors.scaffold,
            appBar: AppBar(title: Text(topic.topicName)),
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quiz.errorMessage!, style: AppTypography.bodyMedium),
                  const SizedBox(height: 20),
                  NexoraButton(
                    label: 'Go back',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          );
        }
        if (quiz.sessionComplete) {
          return _ResultsView(topic: topic);
        }
        if (quiz.sessionFailed) {
          return _FailedTierView(topic: topic);
        }
        if (quiz.showingTierReport && quiz.tierReportSummary != null) {
          return _TierReportView(
            topic: topic,
            summary: quiz.tierReportSummary!,
            onContinue: () {
              context.read<AdaptiveQuizProvider>().continueAfterTierReport();
            },
          );
        }
        final q = quiz.currentQuestion;
        if (q == null) {
          return Scaffold(
            backgroundColor: AppColors.scaffold,
            body: Center(
              child: NexoraButton(
                label: 'Close',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          );
        }

        if (_trackedQuestionId != q.id) {
          final newId = q.id;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            setState(() {
              _trackedQuestionId = newId;
              _questionStart = DateTime.now();
            });
          });
        }
        final tierTotal = quiz.tierTarget.clamp(1, 999);
        final progress = (quiz.answeredInTier + 1) / tierTotal;
        return Scaffold(
          backgroundColor: AppColors.scaffold,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  _SessionHeader(
                    topic: topic,
                    quiz: quiz,
                    difficultyColor: _difficultyColor(quiz.sessionDifficulty),
                  ),
                  const SizedBox(height: 12),
                  _MasteryAndMetaRow(topicId: topic.id),
                  const SizedBox(height: 10),
                  NexoraCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Pass this level with at least ${(AdaptiveQuizProvider.minimumPassRate * 100).round()}% correct to unlock the next.',
                            style: AppTypography.caption.copyWith(height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceVariant,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    q.question,
                    style: AppTypography.h2.copyWith(height: 1.35),
                  ).animate(key: ValueKey(q.id)).fadeIn(duration: 280.ms),
                  const SizedBox(height: 8),
                  Text(
                    'Concept: ${q.topic} · ${quiz.sessionDifficulty.name} level',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ListView.separated(
                      itemCount: q.options.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final isSelected = _selectedOption == i;
                        final isCorrect = i == q.correctIndex;
                        Color bg = AppColors.surface;
                        Color border = AppColors.border;
                        if (_showExplanation) {
                          if (isCorrect) {
                            bg = AppColors.success.withValues(alpha: 0.1);
                            border = AppColors.success;
                          } else if (isSelected) {
                            bg = AppColors.error.withValues(alpha: 0.1);
                            border = AppColors.error;
                          }
                        } else if (isSelected) {
                          bg = AppColors.primaryMuted;
                          border = AppColors.primary;
                        }
                        return GestureDetector(
                          onTap:
                              _showExplanation
                                  ? null
                                  : () => setState(() => _selectedOption = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: border, width: 1.4),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color:
                                        isSelected && !_showExplanation
                                            ? AppColors.primary
                                            : (_showExplanation && isCorrect
                                                ? AppColors.success
                                                : AppColors.surfaceLight),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child:
                                        _showExplanation && isCorrect
                                            ? const Icon(
                                              Icons.check_rounded,
                                              size: 16,
                                              color: Colors.white,
                                            )
                                            : (_showExplanation &&
                                                    isSelected &&
                                                    !isCorrect
                                                ? const Icon(
                                                  Icons.close_rounded,
                                                  size: 16,
                                                  color: AppColors.error,
                                                )
                                                : Text(
                                                  String.fromCharCode(65 + i),
                                                  style: AppTypography
                                                      .labelMedium
                                                      .copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color:
                                                            isSelected &&
                                                                    !_showExplanation
                                                                ? AppColors
                                                                    .onPrimary
                                                                : AppColors
                                                                    .onSurface,
                                                      ),
                                                )),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    q.options[i],
                                    style: AppTypography.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_showExplanation)
                    NexoraCard(
                      padding: const EdgeInsets.all(14),
                      border: Border.all(color: AppColors.border),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _selectedOption == q.correctIndex
                                ? Icons.tips_and_updates_rounded
                                : Icons.school_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              q.explanation,
                              style: AppTypography.bodySmall.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 200.ms),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: NexoraButton(
                      label: _showExplanation ? 'Continue' : 'Submit answer',
                      onPressed: () async {
                        if (!_showExplanation) {
                          if (_selectedOption == null) return;
                          final start = _questionStart ?? DateTime.now();
                          _answerLatencyMs =
                              DateTime.now().difference(start).inMilliseconds;
                          setState(() => _showExplanation = true);
                          return;
                        }
                        final lat = _answerLatencyMs ?? 0;
                        await quiz.submitAnswer(
                          _selectedOption!,
                          responseTimeMs: lat,
                        );
                        if (!mounted) return;
                        setState(() {
                          _selectedOption = null;
                          _showExplanation = false;
                          _answerLatencyMs = null;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SessionHeader extends StatelessWidget {
  const _SessionHeader({
    required this.topic,
    required this.quiz,
    required this.difficultyColor,
  });

  final AdaptiveTopicEntry topic;
  final AdaptiveQuizProvider quiz;
  final Color difficultyColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(topic.topicName, style: AppTypography.h4),
              Text(
                '${quiz.sessionDifficulty.name} · Question ${quiz.answeredInTier + 1} / ${quiz.tierTarget}',
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: difficultyColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: difficultyColor.withValues(alpha: 0.35)),
          ),
          child: Text(
            quiz.sessionDifficulty.name.toUpperCase(),
            style: AppTypography.labelSmall.copyWith(
              color: difficultyColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5E35B1), Color(0xFF311B92)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(Icons.bolt_rounded, color: Colors.white, size: 14),
              const SizedBox(width: 4),
              Text(
                '+${quiz.sessionXp} XP',
                style: AppTypography.labelSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MasteryAndMetaRow extends StatelessWidget {
  const _MasteryAndMetaRow({required this.topicId});

  final String topicId;

  @override
  Widget build(BuildContext context) {
    final mastery = context.watch<MasteryProvider>();
    final progress = context.watch<AdaptiveProgressProvider>();
    final tierLabel = mastery.tier.label;
    final bar = mastery.masteryScore.clamp(0.0, 1.0);

    return NexoraCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Mastery: $tierLabel', style: AppTypography.labelMedium),
              const Spacer(),
              Text(
                'Streak ${progress.adaptiveStreak}',
                style: AppTypography.caption,
              ),
              const SizedBox(width: 10),
              Text(
                'Pace: ${progress.learningPace}',
                style: AppTypography.caption,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: bar,
              minHeight: 8,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(
                MasteryTier.fromScore(mastery.masteryScore) ==
                        MasteryTier.mastered
                    ? AppColors.success
                    : AppColors.primary,
              ),
            ),
          ),
          if (progress.confidenceTrend.length >= 2) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 64,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (
                          var i = 0;
                          i < progress.confidenceTrend.length;
                          i++
                        )
                          FlSpot(i.toDouble(), progress.confidenceTrend[i]),
                      ],
                      isCurved: true,
                      color: const Color(0xFF5E35B1),
                      barWidth: 2,
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              'Confidence trend (recent sessions)',
              style: AppTypography.labelSmall.copyWith(fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultsView extends StatelessWidget {
  const _ResultsView({required this.topic});

  final AdaptiveTopicEntry topic;

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<AdaptiveQuizProvider>();
    final pct = (quiz.sessionAccuracy * 100).round();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text('Session complete', style: AppTypography.h3),
              Text(
                topic.topicName,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  pct >= 70
                      ? Icons.auto_graph_rounded
                      : Icons.psychology_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ).animate().scale(
                begin: const Offset(0.85, 0.85),
                end: const Offset(1, 1),
                duration: 400.ms,
              ),
              const SizedBox(height: 20),
              NexoraCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _miniStat('$pct%', 'Accuracy'),
                        _miniStat(
                          '${(quiz.sessionConfidenceMean * 100).round()}%',
                          'Confidence',
                        ),
                        _miniStat('+${quiz.sessionXp}', 'XP'),
                      ],
                    ),
                    const Divider(height: 28),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Projected mastery band',
                        style: AppTypography.labelMedium,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (quiz.sessionEndingMasteryTier ?? MasteryTier.beginner)
                          .label,
                      style: AppTypography.h4.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Score ${(quiz.sessionEndingMasteryScore * 100).round()} / 100 (model estimate)',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NexoraCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Strengths', style: AppTypography.labelLarge),
                    const SizedBox(height: 8),
                    if (quiz.summaryStrengths.isEmpty)
                      Text(
                        'Keep practicing — consistency builds strengths.',
                        style: AppTypography.caption,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            quiz.summaryStrengths
                                .map(
                                  (s) => Chip(
                                    label: Text(s),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                      ),
                    const SizedBox(height: 14),
                    Text('Weak concepts', style: AppTypography.labelLarge),
                    const SizedBox(height: 8),
                    if (quiz.summaryWeak.isEmpty)
                      Text(
                        'No major weak spots this run.',
                        style: AppTypography.caption,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            quiz.summaryWeak
                                .map(
                                  (s) => Chip(
                                    label: Text(s),
                                    backgroundColor: AppColors.error.withValues(
                                      alpha: 0.08,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                      ),
                    const SizedBox(height: 14),
                    Text('Recommendations', style: AppTypography.labelLarge),
                    const SizedBox(height: 8),
                    ...quiz.summaryRecommendations.map(
                      (r) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.arrow_right_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            Expanded(
                              child: Text(
                                r,
                                style: AppTypography.bodySmall.copyWith(
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              NexoraButton(
                label: 'Done',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat(String v, String l) {
    return Column(
      children: [
        Text(v, style: AppTypography.h3.copyWith(color: AppColors.primary)),
        Text(l, style: AppTypography.caption),
      ],
    );
  }
}

class _TierReportView extends StatelessWidget {
  const _TierReportView({
    required this.topic,
    required this.summary,
    required this.onContinue,
  });

  final AdaptiveTopicEntry topic;
  final TierReportSummary summary;
  final VoidCallback onContinue;

  String _tierTitle(QuestionDifficulty d) {
    switch (d) {
      case QuestionDifficulty.easy:
        return 'Easy';
      case QuestionDifficulty.medium:
        return 'Medium';
      case QuestionDifficulty.hard:
        return 'Hard';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = (summary.accuracy * 100).round();
    final tierName = _tierTitle(summary.completedTier);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.onSurface,
                  ),
                ],
              ),
              Text('$tierName level — report card', style: AppTypography.h3),
              Text(
                topic.topicName,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.4),
                  ),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 44,
                ),
              ).animate().scale(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1, 1),
                duration: 350.ms,
              ),
              const SizedBox(height: 18),
              NexoraCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _trStat('$pct%', 'Score'),
                        _trStat(
                          '${summary.correct}/${summary.total}',
                          'Correct',
                        ),
                        _trStat(
                          '+${summary.xpEarnedInTier}',
                          'XP (this level)',
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'You passed $tierName',
                        style: AppTypography.labelLarge,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Required: ${(AdaptiveQuizProvider.minimumPassRate * 100).round()}% · You scored $pct%.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NexoraCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Strengths ($tierName)',
                      style: AppTypography.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    if (summary.strengths.isEmpty)
                      Text(
                        'Solid foundation — keep the momentum.',
                        style: AppTypography.caption,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            summary.strengths
                                .map(
                                  (s) => Chip(
                                    label: Text(s),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                      ),
                    const SizedBox(height: 14),
                    Text('Areas to polish', style: AppTypography.labelLarge),
                    const SizedBox(height: 8),
                    if (summary.weakConcepts.isEmpty)
                      Text(
                        'No weak spots flagged this round.',
                        style: AppTypography.caption,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            summary.weakConcepts
                                .map(
                                  (s) => Chip(
                                    label: Text(s),
                                    backgroundColor: AppColors.warning
                                        .withValues(alpha: 0.12),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Next: ${summary.nextTierLabel} level (${AdaptiveQuizProvider.questionsPerTier} questions, same pass rule).',
                style: AppTypography.caption.copyWith(
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              NexoraButton(
                label:
                    summary.completedTier == QuestionDifficulty.easy
                        ? 'Continue to Medium'
                        : 'Continue to Hard',
                icon: Icons.arrow_forward_rounded,
                onPressed: onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trStat(String v, String l) {
    return Column(
      children: [
        Text(v, style: AppTypography.h3.copyWith(color: AppColors.primary)),
        Text(l, style: AppTypography.caption),
      ],
    );
  }
}

class _FailedTierView extends StatelessWidget {
  const _FailedTierView({required this.topic});

  final AdaptiveTopicEntry topic;

  String _tierLabel(QuestionDifficulty? d) {
    if (d == null) return '—';
    switch (d) {
      case QuestionDifficulty.easy:
        return 'Easy';
      case QuestionDifficulty.medium:
        return 'Medium';
      case QuestionDifficulty.hard:
        return 'Hard';
    }
  }

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<AdaptiveQuizProvider>();
    final need = (AdaptiveQuizProvider.minimumPassRate * 100).round();
    final got =
        quiz.failedTierTotal == null || quiz.failedTierTotal == 0
            ? 0
            : ((quiz.failedTierCorrect ?? 0) / quiz.failedTierTotal! * 100)
                .round();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                color: AppColors.onSurface,
              ),
              const Spacer(),
              Text('Level not cleared', style: AppTypography.h3),
              Text(
                topic.topicName,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              NexoraCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_tierLabel(quiz.failedAtTier)} — ${quiz.failedTierCorrect ?? 0} / ${quiz.failedTierTotal ?? 0} correct',
                      style: AppTypography.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You needed at least $need% correct to unlock the next level. You scored $got%.',
                      style: AppTypography.bodySmall.copyWith(
                        height: 1.4,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              NexoraButton(
                label: 'Try this topic again',
                icon: Icons.refresh_rounded,
                onPressed: () async {
                  await context
                      .read<AdaptiveQuizProvider>()
                      .retryAfterFailure();
                },
              ),
              const SizedBox(height: 12),
              NexoraButton(
                label: 'Exit',
                onPressed: () => Navigator.pop(context),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
