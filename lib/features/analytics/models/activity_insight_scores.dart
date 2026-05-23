import 'dart:math' as math;

import 'student_analytics_model.dart';

/// Data-driven scores (0–100) derived from Firestore aggregates — updates without Gemini.
class ActivityInsightScores {
  const ActivityInsightScores({
    required this.confidence,
    required this.consistency,
    required this.concepts,
  });

  final int confidence;
  final int consistency;
  final int concepts;

  factory ActivityInsightScores.fromAggregate(StudentAnalyticsAggregate a) {
    // avgQuizAccuracy now includes adaptive sessions (merged in aggregation service)
    final quiz = a.avgQuizAccuracy.clamp(0.0, 1.0);
    final adapt = a.avgAdaptiveAccuracy.clamp(0.0, 1.0);
    final tbConf = (a.avgTeachbackConfidence / 100).clamp(0.0, 1.0);

    final totalSessions = a.quizAttempts; // quiz_results + adaptive combined
    final hasActivity = totalSessions > 0 || a.teachbackSessions > 0;

    // ── CONFIDENCE ─────────────────────────────────────────────────────
    double confBlend;
    if (a.teachbackSessions > 0) {
      confBlend = quiz * 0.35 + adapt * 0.35 + tbConf * 0.30;
    } else if (adapt > 0) {
      confBlend = quiz * 0.45 + adapt * 0.55;
    } else {
      confBlend = quiz;
    }
    if (!hasActivity) confBlend = 0;
    final confidence = (confBlend * 100).round().clamp(0, 100);

    // ── CONSISTENCY ─────────────────────────────────────────────────────
    // Uses variance of recent session accuracies — low variance = consistent
    final recent = a.performanceSummary.recentQuizAccuracy; // now includes adaptive
    int consistency;
    if (recent.length >= 2) {
      final mean = recent.reduce((x, y) => x + y) / recent.length;
      var varSum = 0.0;
      for (final r in recent) {
        final d = r - mean;
        varSum += d * d;
      }
      final sd = math.sqrt(varSum / recent.length);
      // Low SD = high consistency. SD of 0.35 (35%) = 0 score.
      consistency = (100 - (sd / 0.35 * 100)).round().clamp(0, 100);
    } else if (recent.length == 1) {
      // Single session — reward for doing at least one
      consistency = ((recent.first * 60) + 20).round().clamp(20, 75);
    } else {
      // No sessions at all
      final wd = a.performanceSummary.weekdayActivity;
      if (wd.length >= 7) {
        final active = wd.where((v) => v > 0).length;
        consistency = ((active / 7) * 100).round().clamp(0, 100);
      } else {
        consistency =
            (math.min(1.0, totalSessions / 10) * 60).round().clamp(0, 60);
      }
    }

    // ── CONCEPTS ────────────────────────────────────────────────────────
    // Measures depth of understanding: TeachBack conceptual > adaptive > quiz
    final conceptual = (a.avgTeachbackConceptual / 100).clamp(0.0, 1.0);
    int concepts;
    if (a.teachbackSessions > 0) {
      // TeachBack is the strongest signal for conceptual understanding
      concepts = ((conceptual * 0.60 + quiz * 0.25 + adapt * 0.15) * 100)
          .round()
          .clamp(0, 100);
    } else if (a.adaptiveSessionCount > 0) {
      // Adaptive quiz accuracy as proxy for conceptual grasp
      concepts = ((adapt * 0.75 + quiz * 0.25) * 100).round().clamp(0, 100);
    } else {
      concepts = (quiz * 100).round().clamp(0, 100);
    }
    if (!hasActivity) concepts = 0;

    return ActivityInsightScores(
      confidence: confidence,
      consistency: consistency,
      concepts: concepts,
    );
  }
}
