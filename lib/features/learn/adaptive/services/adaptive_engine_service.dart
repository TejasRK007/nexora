import '../../../../shared/models/question_model.dart';
import '../models/mastery_tier.dart';

/// Pure adaptive policy — safe to unit test; swap scoring weights without touching UI.
class AdaptiveEngineService {
  static const int fastAnswerMs = 12000;
  static const int slowAnswerMs = 45000;

  /// Maps response latency to a 0–1 "speed confidence" contribution.
  double speedConfidenceFactor(int responseTimeMs) {
    if (responseTimeMs <= 0) return 0.5;
    if (responseTimeMs <= fastAnswerMs) {
      return 0.55 + 0.45 * (1 - responseTimeMs / fastAnswerMs);
    }
    if (responseTimeMs >= slowAnswerMs) return 0.15;
    final t = (responseTimeMs - fastAnswerMs) / (slowAnswerMs - fastAnswerMs);
    return 0.55 - t * 0.4;
  }

  /// Rolling session confidence from correctness + speed.
  double blendConfidenceSample({
    required bool correct,
    required int responseTimeMs,
  }) {
    final speed = speedConfidenceFactor(responseTimeMs);
    return correct ? (0.55 + 0.45 * speed).clamp(0.0, 1.0) : (0.25 * speed).clamp(0.0, 1.0);
  }

  /// Decide next difficulty from recent performance, pace, and consistency.
  QuestionDifficulty recommendNextDifficulty({
    required QuestionDifficulty current,
    required int consecutiveCorrect,
    required int consecutiveWrong,
    required List<bool> lastFiveCorrect,
    required double recentAccuracy,
    required int medianRecentLatencyMs,
  }) {
    if (consecutiveWrong >= 2) {
      return _stepDown(current);
    }
    if (consecutiveCorrect >= 3 && recentAccuracy >= 0.66 && medianRecentLatencyMs <= fastAnswerMs + 5000) {
      return _stepUp(current);
    }
    if (lastFiveCorrect.length >= 4) {
      final acc = lastFiveCorrect.where((e) => e).length / lastFiveCorrect.length;
      if (acc <= 0.35) return _stepDown(current);
      if (acc >= 0.85 && medianRecentLatencyMs <= slowAnswerMs) return _stepUp(current);
    }
    return current;
  }

  QuestionDifficulty _stepUp(QuestionDifficulty d) {
    switch (d) {
      case QuestionDifficulty.easy:
        return QuestionDifficulty.medium;
      case QuestionDifficulty.medium:
        return QuestionDifficulty.hard;
      case QuestionDifficulty.hard:
        return QuestionDifficulty.hard;
    }
  }

  QuestionDifficulty _stepDown(QuestionDifficulty d) {
    switch (d) {
      case QuestionDifficulty.easy:
        return QuestionDifficulty.easy;
      case QuestionDifficulty.medium:
        return QuestionDifficulty.easy;
      case QuestionDifficulty.hard:
        return QuestionDifficulty.medium;
    }
  }

  /// Learning pace label for dashboards.
  String paceLabel(List<int> latenciesMs) {
    if (latenciesMs.isEmpty) return 'Calibrating';
    latenciesMs.sort();
    final med = latenciesMs[latenciesMs.length ~/ 2];
    if (med < fastAnswerMs) return 'Fast';
    if (med > slowAnswerMs) return 'Thoughtful';
    return 'Steady';
  }

  /// Merge prior mastery with session accuracy (simple exponential blend).
  double mergeMasteryScore({
    required double prior01,
    required double sessionAccuracy01,
    required double hardBonus,
  }) {
    final blended = prior01 * 0.65 + sessionAccuracy01 * 0.3 + hardBonus * 0.05;
    return blended.clamp(0.0, 1.0);
  }

  double hardQuestionBonus({
    required int hardCorrect,
    required int hardAttempted,
  }) {
    if (hardAttempted == 0) return 0;
    return (hardCorrect / hardAttempted) * 0.15;
  }

  List<String> rankedWeakConcepts(Map<String, int> wrongByConcept) {
    final entries = wrongByConcept.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.where((e) => e.value > 0).map((e) => e.key).take(5).toList();
  }

  List<String> inferStrengths(Map<String, int> correctByConcept, Map<String, int> wrongByConcept) {
    final strengths = <String>[];
    for (final e in correctByConcept.entries) {
      final w = wrongByConcept[e.key] ?? 0;
      if (e.value >= 2 && w == 0) strengths.add(e.key);
    }
    return strengths.take(4).toList();
  }

  MasteryTier tierForScore(double mastery01) => MasteryTier.fromScore(mastery01);

  /// Heuristic revision tips — future: replace with Gemini / OpenRouter.
  List<String> buildRecommendations({
    required List<String> weakConcepts,
    required QuestionDifficulty endDifficulty,
    required double sessionAccuracy,
  }) {
    final tips = <String>[];
    if (weakConcepts.isNotEmpty) {
      tips.add('Spend 10 minutes on: ${weakConcepts.take(2).join(', ')}.');
    }
    if (sessionAccuracy < 0.5) {
      tips.add('Try shorter sessions with easier drills, then ramp difficulty.');
    } else if (endDifficulty == QuestionDifficulty.hard && sessionAccuracy >= 0.6) {
      tips.add('Challenge retention: revisit this topic in 24–48 hours.');
    } else {
      tips.add('Maintain streaks — short daily bursts beat rare long cram sessions.');
    }
    return tips;
  }
}
