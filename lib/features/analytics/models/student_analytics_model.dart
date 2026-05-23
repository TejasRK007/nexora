import 'performance_summary_model.dart';

/// Aggregated Firestore-backed view of a student's learning journey.
class StudentAnalyticsAggregate {
  final String uid;
  final int totalXp;
  final int streakDays;
  final double estimatedStudyHours;
  final int quizAttempts;
  final double avgQuizAccuracy;
  final int teachbackSessions;
  final double avgTeachbackConceptual;
  final double avgTeachbackClarity;
  final double avgTeachbackConfidence;
  final int contestSessions;
  final double avgContestAccuracy;
  final int revivaConceptCount;
  final int tutorChatSessions;
  final int leaderboardTotalXp;
  final int leaderboardContestsPlayed;
  final List<String> inferredWeakTopics;
  final List<String> inferredStrongTopics;
  final List<Map<String, dynamic>> recentQuizRows;
  final List<Map<String, dynamic>> teachbackSnippetRows;
  final PerformanceSummary performanceSummary;
  final DateTime aggregatedAt;

  /// Profile `selectedSubjects` (normalized for UI).
  final List<String> enrolledSubjects;

  /// Adaptive Challenge `quiz_sessions` count (last fetch window).
  final int adaptiveSessionCount;

  /// Mean session accuracy from adaptive `quiz_sessions` (0–1).
  final double avgAdaptiveAccuracy;

  /// Short headline for Progress "Area of improvement" (data-driven).
  final String improvementHeadline;

  /// Supporting copy (quiz + adaptive + contests context).
  final String improvementSubtitle;

  const StudentAnalyticsAggregate({
    required this.uid,
    required this.totalXp,
    required this.streakDays,
    required this.estimatedStudyHours,
    required this.quizAttempts,
    required this.avgQuizAccuracy,
    required this.teachbackSessions,
    required this.avgTeachbackConceptual,
    required this.avgTeachbackClarity,
    required this.avgTeachbackConfidence,
    required this.contestSessions,
    required this.avgContestAccuracy,
    required this.revivaConceptCount,
    required this.tutorChatSessions,
    required this.leaderboardTotalXp,
    required this.leaderboardContestsPlayed,
    required this.inferredWeakTopics,
    required this.inferredStrongTopics,
    required this.recentQuizRows,
    required this.teachbackSnippetRows,
    required this.performanceSummary,
    required this.aggregatedAt,
    this.enrolledSubjects = const [],
    this.adaptiveSessionCount = 0,
    this.avgAdaptiveAccuracy = 0,
    this.improvementHeadline = '',
    this.improvementSubtitle = '',
  });

  factory StudentAnalyticsAggregate.empty(String uid) =>
      StudentAnalyticsAggregate(
        uid: uid,
        totalXp: 0,
        streakDays: 0,
        estimatedStudyHours: 0,
        quizAttempts: 0,
        avgQuizAccuracy: 0,
        teachbackSessions: 0,
        avgTeachbackConceptual: 0,
        avgTeachbackClarity: 0,
        avgTeachbackConfidence: 0,
        contestSessions: 0,
        avgContestAccuracy: 0,
        revivaConceptCount: 0,
        tutorChatSessions: 0,
        leaderboardTotalXp: 0,
        leaderboardContestsPlayed: 0,
        inferredWeakTopics: const [],
        inferredStrongTopics: const [],
        recentQuizRows: const [],
        teachbackSnippetRows: const [],
        performanceSummary: const PerformanceSummary(),
        aggregatedAt: DateTime.now(),
        enrolledSubjects: const [],
        adaptiveSessionCount: 0,
        avgAdaptiveAccuracy: 0,
        improvementHeadline: '',
        improvementSubtitle: '',
      );

  factory StudentAnalyticsAggregate.fromMap(Map<String, dynamic> map) {
    return StudentAnalyticsAggregate(
      uid: map['uid']?.toString() ?? '',
      totalXp: (map['totalXp'] as num?)?.toInt() ?? 0,
      streakDays: (map['streakDays'] as num?)?.toInt() ?? 0,
      estimatedStudyHours:
          (map['estimatedStudyHours'] as num?)?.toDouble() ?? 0,
      quizAttempts: (map['quizAttempts'] as num?)?.toInt() ?? 0,
      avgQuizAccuracy: (map['avgQuizAccuracy'] as num?)?.toDouble() ?? 0,
      teachbackSessions: (map['teachbackSessions'] as num?)?.toInt() ?? 0,
      avgTeachbackConceptual:
          (map['avgTeachbackConceptual'] as num?)?.toDouble() ?? 0,
      avgTeachbackClarity:
          (map['avgTeachbackClarity'] as num?)?.toDouble() ?? 0,
      avgTeachbackConfidence:
          (map['avgTeachbackConfidence'] as num?)?.toDouble() ?? 0,
      contestSessions: (map['contestSessions'] as num?)?.toInt() ?? 0,
      avgContestAccuracy:
          (map['avgContestAccuracy'] as num?)?.toDouble() ?? 0,
      revivaConceptCount: (map['revivaConceptCount'] as num?)?.toInt() ?? 0,
      tutorChatSessions: (map['tutorChatSessions'] as num?)?.toInt() ?? 0,
      leaderboardTotalXp: (map['leaderboardTotalXp'] as num?)?.toInt() ?? 0,
      leaderboardContestsPlayed:
          (map['leaderboardContestsPlayed'] as num?)?.toInt() ?? 0,
      inferredWeakTopics: List<String>.from(map['inferredWeakTopics'] ?? []),
      inferredStrongTopics:
          List<String>.from(map['inferredStrongTopics'] ?? []),
      recentQuizRows: (map['recentQuizRows'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      teachbackSnippetRows: (map['teachbackSnippetRows'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      performanceSummary: PerformanceSummary.fromMap(
        map['performanceSummary'] != null
            ? Map<String, dynamic>.from(map['performanceSummary'] as Map)
            : null,
      ),
      aggregatedAt: map['aggregatedAt'] != null
          ? DateTime.tryParse(map['aggregatedAt'].toString()) ??
              DateTime.now()
          : DateTime.now(),
      enrolledSubjects: List<String>.from(map['enrolledSubjects'] ?? []),
      adaptiveSessionCount: (map['adaptiveSessionCount'] as num?)?.toInt() ?? 0,
      avgAdaptiveAccuracy: (map['avgAdaptiveAccuracy'] as num?)?.toDouble() ?? 0,
      improvementHeadline: map['improvementHeadline']?.toString() ?? '',
      improvementSubtitle: map['improvementSubtitle']?.toString() ?? '',
    );
  }

  StudentAnalyticsAggregate copyWith({
    int? totalXp,
    int? streakDays,
    DateTime? aggregatedAt,
    List<String>? enrolledSubjects,
    int? adaptiveSessionCount,
    double? avgAdaptiveAccuracy,
    String? improvementHeadline,
    String? improvementSubtitle,
  }) =>
      StudentAnalyticsAggregate(
        uid: uid,
        totalXp: totalXp ?? this.totalXp,
        streakDays: streakDays ?? this.streakDays,
        estimatedStudyHours: estimatedStudyHours,
        quizAttempts: quizAttempts,
        avgQuizAccuracy: avgQuizAccuracy,
        teachbackSessions: teachbackSessions,
        avgTeachbackConceptual: avgTeachbackConceptual,
        avgTeachbackClarity: avgTeachbackClarity,
        avgTeachbackConfidence: avgTeachbackConfidence,
        contestSessions: contestSessions,
        avgContestAccuracy: avgContestAccuracy,
        revivaConceptCount: revivaConceptCount,
        tutorChatSessions: tutorChatSessions,
        leaderboardTotalXp: leaderboardTotalXp,
        leaderboardContestsPlayed: leaderboardContestsPlayed,
        inferredWeakTopics: inferredWeakTopics,
        inferredStrongTopics: inferredStrongTopics,
        recentQuizRows: recentQuizRows,
        teachbackSnippetRows: teachbackSnippetRows,
        performanceSummary: performanceSummary,
        aggregatedAt: aggregatedAt ?? this.aggregatedAt,
        enrolledSubjects: enrolledSubjects ?? this.enrolledSubjects,
        adaptiveSessionCount: adaptiveSessionCount ?? this.adaptiveSessionCount,
        avgAdaptiveAccuracy: avgAdaptiveAccuracy ?? this.avgAdaptiveAccuracy,
        improvementHeadline: improvementHeadline ?? this.improvementHeadline,
        improvementSubtitle: improvementSubtitle ?? this.improvementSubtitle,
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'totalXp': totalXp,
        'streakDays': streakDays,
        'estimatedStudyHours': estimatedStudyHours,
        'quizAttempts': quizAttempts,
        'avgQuizAccuracy': avgQuizAccuracy,
        'teachbackSessions': teachbackSessions,
        'avgTeachbackConceptual': avgTeachbackConceptual,
        'avgTeachbackClarity': avgTeachbackClarity,
        'avgTeachbackConfidence': avgTeachbackConfidence,
        'contestSessions': contestSessions,
        'avgContestAccuracy': avgContestAccuracy,
        'revivaConceptCount': revivaConceptCount,
        'tutorChatSessions': tutorChatSessions,
        'leaderboardTotalXp': leaderboardTotalXp,
        'leaderboardContestsPlayed': leaderboardContestsPlayed,
        'inferredWeakTopics': inferredWeakTopics,
        'inferredStrongTopics': inferredStrongTopics,
        'recentQuizRows': recentQuizRows,
        'teachbackSnippetRows': teachbackSnippetRows,
        'performanceSummary': performanceSummary.toMap(),
        'aggregatedAt': aggregatedAt.toIso8601String(),
        'enrolledSubjects': enrolledSubjects,
        'adaptiveSessionCount': adaptiveSessionCount,
        'avgAdaptiveAccuracy': avgAdaptiveAccuracy,
        'improvementHeadline': improvementHeadline,
        'improvementSubtitle': improvementSubtitle,
      };

  /// Compact JSON for Gemini prompt (avoid huge payloads).
  Map<String, dynamic> toAnalysisPayload() => {
        'uid': uid,
        'totalXp': totalXp,
        'streakDays': streakDays,
        'estimatedStudyHours': estimatedStudyHours,
        'quiz': {
          'attempts': quizAttempts,
          'avgAccuracy': avgQuizAccuracy,
          'weakSubjects': inferredWeakTopics,
          'strongSubjects': inferredStrongTopics,
        },
        'teachback': {
          'sessions': teachbackSessions,
          'avgConceptual': avgTeachbackConceptual,
          'avgClarity': avgTeachbackClarity,
          'avgConfidence': avgTeachbackConfidence,
        },
        'contests': {
          'sessions': contestSessions,
          'avgAccuracy': avgContestAccuracy,
        },
        'adaptive': {
          'sessions': adaptiveSessionCount,
          'avgAccuracy': avgAdaptiveAccuracy,
        },
        'improvement': {
          'headline': improvementHeadline,
          'subtitle': improvementSubtitle,
          'enrolledSubjects': enrolledSubjects,
        },
        'revision': {
          'revivaConcepts': revivaConceptCount,
        },
        'tutorChat': {
          'sessions': tutorChatSessions,
        },
        'leaderboard': {
          'totalXp': leaderboardTotalXp,
          'contestsPlayed': leaderboardContestsPlayed,
        },
        'recentQuizzes': recentQuizRows.take(12).toList(),
        'teachbackSnippets': teachbackSnippetRows.take(6).toList(),
      };
}
