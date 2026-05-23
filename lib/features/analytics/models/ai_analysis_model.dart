import 'dart:convert';

import 'activity_insight_scores.dart';
import 'student_analytics_model.dart';

/// Structured output from Gemini learning analyst (JSON).
class AiLearningInsights {
  final String overallLevel;
  final String masteryLevel;
  final int confidenceScore;
  final int consistencyScore;
  final int conceptualUnderstanding;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> weakTopics;
  final List<String> strongTopics;
  final List<String> improvementAreas;
  final List<String> studyRecommendations;
  final List<String> revisionSuggestions;
  final String learningStyle;
  final List<String> roadmap;
  final String aiSummary;

  const AiLearningInsights({
    required this.overallLevel,
    required this.masteryLevel,
    required this.confidenceScore,
    required this.consistencyScore,
    required this.conceptualUnderstanding,
    required this.strengths,
    required this.weaknesses,
    required this.weakTopics,
    required this.strongTopics,
    required this.improvementAreas,
    required this.studyRecommendations,
    required this.revisionSuggestions,
    required this.learningStyle,
    required this.roadmap,
    required this.aiSummary,
  });

  factory AiLearningInsights.empty() => const AiLearningInsights(
        overallLevel: 'Unknown',
        masteryLevel: 'Not enough data',
        confidenceScore: 0,
        consistencyScore: 0,
        conceptualUnderstanding: 0,
        strengths: [],
        weaknesses: [],
        weakTopics: [],
        strongTopics: [],
        improvementAreas: [],
        studyRecommendations: [
          'Complete a few quizzes and TeachBack sessions so Nexora can analyze your learning.',
        ],
        revisionSuggestions: [],
        learningStyle: 'Not yet determined',
        roadmap: [
          'Set a daily study goal',
          'Try one TeachBack on your weakest topic',
        ],
        aiSummary:
            'There is not enough activity yet to generate a full AI profile. Keep learning — insights will appear here.',
      );

  factory AiLearningInsights.fromJson(Map<String, dynamic> json) {
    int safeScore(dynamic v) {
      if (v is num) return v.round().clamp(0, 100);
      return int.tryParse(v?.toString() ?? '')?.clamp(0, 100) ?? 0;
    }

    List<String> safeList(dynamic v) {
      if (v is! List) return [];
      return v
          .map((e) {
            if (e is String) return e;
            if (e is Map) {
              return e['title']?.toString() ??
                  e['text']?.toString() ??
                  e['step']?.toString() ??
                  '';
            }
            return e.toString();
          })
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    return AiLearningInsights(
      overallLevel: json['overallLevel']?.toString() ?? 'Intermediate',
      masteryLevel: json['masteryLevel']?.toString() ?? 'Developing',
      confidenceScore: safeScore(json['confidenceScore']),
      consistencyScore: safeScore(json['consistencyScore']),
      conceptualUnderstanding: safeScore(json['conceptualUnderstanding']),
      strengths: safeList(json['strengths']),
      weaknesses: safeList(json['weaknesses']),
      weakTopics: safeList(json['weakTopics']),
      strongTopics: safeList(json['strongTopics']),
      improvementAreas: safeList(json['improvementAreas']),
      studyRecommendations: safeList(json['studyRecommendations']),
      revisionSuggestions: safeList(json['revisionSuggestions']),
      learningStyle: json['learningStyle']?.toString() ?? '',
      roadmap: safeList(json['roadmap']),
      aiSummary: json['aiSummary']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'overallLevel': overallLevel,
        'masteryLevel': masteryLevel,
        'confidenceScore': confidenceScore,
        'consistencyScore': consistencyScore,
        'conceptualUnderstanding': conceptualUnderstanding,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'weakTopics': weakTopics,
        'strongTopics': strongTopics,
        'improvementAreas': improvementAreas,
        'studyRecommendations': studyRecommendations,
        'revisionSuggestions': revisionSuggestions,
        'learningStyle': learningStyle,
        'roadmap': roadmap,
        'aiSummary': aiSummary,
      };

  /// Parses model JSON text; on failure returns [empty] unless [throwOnError].
  static AiLearningInsights parseModelText(String text,
      {bool throwOnError = false}) {
    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceFirst(RegExp(r'^```json?\s*'), '');
      cleaned = cleaned.replaceFirst(RegExp(r'\s*```\s*$'), '');
    }
    final extracted = _extractBalancedJson(cleaned) ?? cleaned;
    try {
      final map = json.decode(extracted) as Map<String, dynamic>;
      return AiLearningInsights.fromJson(map);
    } catch (_) {
      if (throwOnError) rethrow;
      final fallback = _extractBalancedJson(text);
      if (fallback != null && fallback != extracted) {
        try {
          final map = json.decode(fallback) as Map<String, dynamic>;
          return AiLearningInsights.fromJson(map);
        } catch (_) {}
      }
      return AiLearningInsights.empty();
    }
  }

  /// Live narrative + scores from Firestore aggregates (no Gemini).
  factory AiLearningInsights.fromAggregateHeuristic(
      StudentAnalyticsAggregate a) {
    final live = ActivityInsightScores.fromAggregate(a);
    final hasActivity = a.quizAttempts > 0 ||
        a.adaptiveSessionCount > 0 ||
        a.teachbackSessions > 0;

    final strengths = <String>[];
    if (a.avgQuizAccuracy >= 0.72) {
      strengths.add(
        'Quiz accuracy averages ${(a.avgQuizAccuracy * 100).round()}%.',
      );
    }
    if (a.adaptiveSessionCount > 0 && a.avgAdaptiveAccuracy >= 0.62) {
      strengths.add(
        'Adaptive Challenge runs at ${(a.avgAdaptiveAccuracy * 100).round()}% over ${a.adaptiveSessionCount} session(s).',
      );
    }
    if (a.teachbackSessions >= 2 && a.avgTeachbackConceptual >= 62) {
      strengths.add(
        'TeachBack conceptual scores sit around ${a.avgTeachbackConceptual.round()}/100.',
      );
    }
    if (a.contestSessions > 0 && a.avgContestAccuracy >= 0.52) {
      strengths.add(
        'Contests: ${(a.avgContestAccuracy * 100).round()}% accuracy across ${a.contestSessions} session(s).',
      );
    }
    if (strengths.isEmpty) {
      strengths.add(
        'Complete quizzes, Adaptive Challenge tiers, or a TeachBack — this section fills in automatically.',
      );
    }

    final weaknesses = <String>[];
    if (a.inferredWeakTopics.isNotEmpty) {
      weaknesses.add(
        'Weaker quiz subjects: ${a.inferredWeakTopics.take(5).join(', ')}.',
      );
    }
    if (a.avgAdaptiveAccuracy > 0 && a.avgAdaptiveAccuracy < 0.55) {
      weaknesses.add(
        'Adaptive accuracy is ${(a.avgAdaptiveAccuracy * 100).round()}%; slow down on harder tiers.',
      );
    }
    if (a.avgContestAccuracy > 0 && a.avgContestAccuracy < 0.48) {
      weaknesses.add(
        'Contest accuracy under pressure is ${(a.avgContestAccuracy * 100).round()}%.',
      );
    }
    if (weaknesses.isEmpty && hasActivity) {
      weaknesses.add(
        'No major red flags in the latest window — push depth to unlock sharper tips.',
      );
    } else if (weaknesses.isEmpty) {
      weaknesses.add('Not enough graded activity yet to highlight gaps.');
    }

    final improvementAreas = <String>[];
    if (a.improvementHeadline.isNotEmpty) {
      improvementAreas.add(a.improvementHeadline);
    }
    if (a.improvementSubtitle.isNotEmpty) {
      improvementAreas.add(a.improvementSubtitle);
    }

    final studyRecommendations = <String>[
      if (a.inferredWeakTopics.isNotEmpty)
        'Run topic quizzes for ${a.inferredWeakTopics.first}, then match those topics in Adaptive Challenge.',
      if (a.adaptiveSessionCount < 3)
        'Complete a few Adaptive Challenge sessions so mastery signals stabilize.',
      if (a.teachbackSessions < 1)
        'One short TeachBack on a weak topic boosts conceptual tracking.',
    ];

    final revisionSuggestions = <String>[
      if (a.revivaConceptCount > 0)
        'Reviva has ${a.revivaConceptCount} concept card(s) — revisit the lowest-confidence ones.',
      if (a.leaderboardTotalXp > 0)
        'Leaderboard XP ${a.leaderboardTotalXp}: pair contests with targeted quizzes before the next live round.',
    ];

    final overall = !hasActivity
        ? 'Getting started'
        : ((a.avgQuizAccuracy + a.avgAdaptiveAccuracy) / 2 >= 0.72)
            ? 'Strong momentum'
            : ((a.avgQuizAccuracy + a.avgAdaptiveAccuracy) / 2 >= 0.55)
                ? 'Steady progress'
                : 'Building foundations';

    final mastery = !hasActivity
        ? 'Collecting baseline'
        : (a.avgQuizAccuracy >= 0.75)
            ? 'High quiz signal'
            : (a.avgAdaptiveAccuracy >= 0.7)
                ? 'Adaptive depth'
                : 'Developing';

    final summary = !hasActivity
        ? 'There is not enough activity yet for a full AI narrative. Scores below already reflect your latest quizzes, Adaptive runs, and assessments.'
        : 'Live view from your latest quizzes, Adaptive Challenge, contests, and TeachBack. '
            'Gemini commentary (when enabled) augments this; rings and topic chips refresh as you learn.';

    return AiLearningInsights(
      overallLevel: overall,
      masteryLevel: mastery,
      confidenceScore: live.confidence,
      consistencyScore: live.consistency,
      conceptualUnderstanding: live.concepts,
      strengths: strengths,
      weaknesses: weaknesses,
      weakTopics: List<String>.from(a.inferredWeakTopics),
      strongTopics: List<String>.from(a.inferredStrongTopics),
      improvementAreas: improvementAreas,
      studyRecommendations: studyRecommendations,
      revisionSuggestions: revisionSuggestions,
      learningStyle: hasActivity ? 'Data-driven (live)' : 'Not yet determined',
      roadmap: [
        if (a.improvementHeadline.isNotEmpty) a.improvementHeadline,
        'Open Performance data below for trends by day and subject.',
      ],
      aiSummary: summary,
    );
  }

  /// Pulls the first `{ ... }` JSON object from noisy model output.
  static String? _extractBalancedJson(String text) {
    final start = text.indexOf('{');
    if (start < 0) return null;
    var depth = 0;
    for (var i = start; i < text.length; i++) {
      final c = text[i];
      if (c == '{') {
        depth++;
      } else if (c == '}') {
        depth--;
        if (depth == 0) {
          return text.substring(start, i + 1);
        }
      }
    }
    return null;
  }

  Map<String, dynamic> toMap() => {
        'overallLevel': overallLevel,
        'masteryLevel': masteryLevel,
        'confidenceScore': confidenceScore,
        'consistencyScore': consistencyScore,
        'conceptualUnderstanding': conceptualUnderstanding,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'weakTopics': weakTopics,
        'strongTopics': strongTopics,
        'improvementAreas': improvementAreas,
        'studyRecommendations': studyRecommendations,
        'revisionSuggestions': revisionSuggestions,
        'learningStyle': learningStyle,
        'roadmap': roadmap,
        'aiSummary': aiSummary,
      };
}
