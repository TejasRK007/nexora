import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../learn/adaptive/models/adaptive_topic_catalog.dart';
import '../models/performance_summary_model.dart';
import '../models/student_analytics_model.dart';

/// Pulls learner signals from Firestore across Nexora collections.
///
/// Sources include `users`, `progress`, `quiz_results`, TeachBack sessions,
/// `contest_results` participants, Reviva, `chat_sessions`, and `leaderboards`.
/// Designed to tolerate missing indexes or empty collections.
/// Future: fold in dedicated `learning_progress/{uid}` when available.
class AnalyticsAggregationService {
  AnalyticsAggregationService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<StudentAnalyticsAggregate> buildAggregate(String uid) async {
    if (uid.isEmpty) return StudentAnalyticsAggregate.empty('');

    DocumentSnapshot<Object?>? userSnap;
    DocumentSnapshot<Object?>? progressSnap;
    QuerySnapshot<Object?>? quizSnap;
    QuerySnapshot<Object?>? teachSnap;
    QuerySnapshot<Object?>? contestSnap;
    QuerySnapshot<Object?>? revivaSnap;
    QuerySnapshot<Object?>? chatSnap;
    DocumentSnapshot<Object?>? leaderboardSnap;

    try {
      userSnap = await _db.collection('users').doc(uid).get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] users/$uid: $e');
    }
    try {
      progressSnap = await _db.collection('progress').doc(uid).get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] progress/$uid: $e');
    }
    try {
      quizSnap = await _db
          .collection('quiz_results')
          .where('uid', isEqualTo: uid)
          .limit(50)
          .get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] quiz_results: $e');
    }
    try {
      teachSnap = await _db
          .collection('teachback')
          .doc(uid)
          .collection('sessions')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] teachback sessions: $e');
    }
    try {
      contestSnap = await _db
          .collectionGroup('participants')
          .where('uid', isEqualTo: uid)
          .limit(30)
          .get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] contest participants: $e');
    }
    try {
      revivaSnap =
          await _db.collection('users').doc(uid).collection('reviva').limit(40).get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] reviva: $e');
    }
    try {
      chatSnap = await _db
          .collection('chat_sessions')
          .where('uid', isEqualTo: uid)
          .limit(40)
          .get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] chat_sessions: $e');
    }
    try {
      leaderboardSnap = await _db.collection('leaderboards').doc(uid).get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] leaderboards: $e');
    }

    final user = userSnap?.data() as Map<String, dynamic>? ?? {};
    final progress = progressSnap?.data() as Map<String, dynamic>? ?? {};

    final totalXp = ((user['xp'] as num?) ?? (progress['xp'] as num?) ?? 0)
        .toInt();
    final streakDays = ((user['streakDays'] as num?) ??
            (user['streak'] as num?) ??
            0)
        .toInt();

    final weekly = (user['weeklyStudyHours'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        List<double>.filled(7, 0);
    final estimatedStudyHours = weekly.fold<double>(0, (a, b) => a + b) +
        ((user['totalStudyMinutes'] as num?)?.toDouble() ?? 0) / 60.0;

    final quizDocs = quizSnap?.docs ?? const <QueryDocumentSnapshot>[];
    final quizRows = <Map<String, dynamic>>[];
    final subjectTotals = <String, List<double>>{};
    final accuracies = <double>[];

    for (final d in quizDocs) {
      final m = d.data() as Map<String, dynamic>;
      quizRows.add({
        'subjectId': m['subjectId'],
        'score': m['score'],
        'total': m['total'],
        'timestamp': m['timestamp']?.toString(),
      });
      final sid = m['subjectId']?.toString() ?? 'general';
      final score = (m['score'] as num?)?.toDouble() ?? 0;
      final total = (m['total'] as num?)?.toDouble() ?? 1;
      final double acc = total <= 0
          ? 0.0
          : ((score / total).clamp(0.0, 1.0) as num).toDouble();
      accuracies.add(acc);
      subjectTotals.putIfAbsent(sid, () => []).add(acc);
    }

    var avgQuiz = 0.0;
    if (accuracies.isNotEmpty) {
      avgQuiz = accuracies.reduce((a, b) => a + b) / accuracies.length;
    }

    final subjectAccuracy = <String, double>{};
    subjectTotals.forEach((k, list) {
      if (list.isEmpty) return;
      subjectAccuracy[k] = list.reduce((a, b) => a + b) / list.length;
    });

    final weakTopics = subjectAccuracy.entries
        .where((e) => e.value < 0.55)
        .map((e) => e.key)
        .toList();
    final strongTopics = subjectAccuracy.entries
        .where((e) => e.value >= 0.75)
        .map((e) => e.key)
        .toList();

    final teachDocs = teachSnap?.docs ?? const <QueryDocumentSnapshot>[];
    final teachSnippets = <Map<String, dynamic>>[];
    final tbScores = <double>[];
    var sumConcept = 0.0, sumClarity = 0.0, sumConf = 0.0;
    var nScores = 0;

    for (final d in teachDocs) {
      final m = d.data() as Map<String, dynamic>;
      final scores = m['scores'] as Map<String, dynamic>?;
      final analysis = m['analysis'] as Map<String, dynamic>?;
      final c = (scores?['conceptual'] as num?)?.toInt() ??
          (analysis?['conceptualScore'] as num?)?.toInt() ??
          0;
      final cl = (scores?['clarity'] as num?)?.toInt() ??
          (analysis?['clarityScore'] as num?)?.toInt() ??
          0;
      final cf = (scores?['confidence'] as num?)?.toInt() ??
          (analysis?['confidenceScore'] as num?)?.toInt() ??
          0;
      if (c + cl + cf > 0) {
        sumConcept += c;
        sumClarity += cl;
        sumConf += cf;
        nScores++;
        tbScores.add(((c + cl + cf) / 3).clamp(0, 100).toDouble());
      }
      teachSnippets.add({
        'topic': m['detectedTopic'],
        'subject': m['detectedSubject'],
        'masteryLevel': analysis?['masteryLevel'] ?? m['masteryLevel'],
      });
    }

    final avgConcept = nScores == 0 ? 0.0 : sumConcept / nScores;
    final avgClarity = nScores == 0 ? 0.0 : sumClarity / nScores;
    final avgConf = nScores == 0 ? 0.0 : sumConf / nScores;

    final contestDocs = (contestSnap?.docs ?? const <QueryDocumentSnapshot>[])
        .where((d) => d.reference.path.contains('contest_results'))
        .toList();
    var contestAccSum = 0.0;
    var contestAccN = 0;
    for (final d in contestDocs) {
      final m = d.data() as Map<String, dynamic>;
      final ca = m['correctAnswers'];
      final ta = m['totalAnswered'];
      if (ca is num && ta is num && ta > 0) {
        contestAccSum += (ca / ta).clamp(0, 1).toDouble();
        contestAccN++;
      }
    }
    final avgContestAcc =
        contestAccN == 0 ? 0.0 : contestAccSum / contestAccN;

    QuerySnapshot<Object?>? adaptiveSnap;
    try {
      adaptiveSnap = await _db
          .collection('quiz_sessions')
          .where('uid', isEqualTo: uid)
          .limit(50)
          .get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] quiz_sessions: $e');
    }

    QuerySnapshot<Object?>? topicMasterySnap;
    try {
      topicMasterySnap = await _db
          .collection('topic_mastery')
          .where('uid', isEqualTo: uid)
          .limit(40)
          .get();
    } catch (e) {
      debugPrint('[AnalyticsAggregation] topic_mastery: $e');
    }

    final adaptiveDocs = adaptiveSnap?.docs ?? const <QueryDocumentSnapshot>[];
    final adaptiveAccSamples = <double>[];
    final adaptiveTopicAccMap = <String, List<double>>{};
    final adaptiveWeakConceptsAll = <String>{};

    for (final d in adaptiveDocs) {
      final m = d.data() as Map<String, dynamic>;
      final topicName = m['topicName']?.toString() ?? '';

      // Compute accuracy from available fields
      double? acc;
      final rawAcc = m['accuracy'];
      if (rawAcc is num) {
        acc = rawAcc.toDouble().clamp(0.0, 1.0);
      } else {
        final correct = (m['correct'] as num?)?.toInt() ?? 0;
        final answered = (m['answered'] as num?)?.toInt() ??
            (m['failedTotal'] != null
                ? correct + ((m['failedTotal'] as num?)?.toInt() ?? 0)
                : 0);
        if (answered > 0) acc = (correct / answered).clamp(0.0, 1.0);
      }
      if (acc != null) {
        adaptiveAccSamples.add(acc);
        if (topicName.isNotEmpty) {
          adaptiveTopicAccMap.putIfAbsent(topicName, () => []).add(acc);
        }
      }

      // Collect weakConcepts
      final wc = m['weakConcepts'];
      if (wc is List) {
        for (final c in wc) {
          final s = c?.toString().trim() ?? '';
          if (s.isNotEmpty) adaptiveWeakConceptsAll.add(s);
        }
      }
    }

    final avgAdaptiveAcc = adaptiveAccSamples.isEmpty
        ? 0.0
        : adaptiveAccSamples.reduce((a, b) => a + b) / adaptiveAccSamples.length;

    // Per-topic accuracy → weak topics from adaptive
    final adaptiveTopicAcc = adaptiveTopicAccMap.map(
      (k, v) => MapEntry(k, v.reduce((a, b) => a + b) / v.length),
    );
    final adaptiveWeakTopics = adaptiveTopicAcc.entries
        .where((e) => e.value < 0.65)
        .map((e) => e.key)
        .toList();
    final adaptiveStrongTopics = adaptiveTopicAcc.entries
        .where((e) => e.value >= 0.80)
        .map((e) => e.key)
        .toList();

    final enrolledSubjects = List<String>.from(user['selectedSubjects'] ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final improvement = _computeImprovementFocus(
      enrolledSubjects: enrolledSubjects,
      topicMasteryDocs: topicMasterySnap?.docs ?? const [],
      weakTopicIdsFromQuiz: weakTopics,
      subjectAccuracy: subjectAccuracy,
      avgQuizAccuracy: avgQuiz,
      avgAdaptiveAccuracy: avgAdaptiveAcc,
      avgContestAccuracy: avgContestAcc,
    );

    final revivaCount = revivaSnap?.docs.length ?? 0;
    final tutorChatSessions = chatSnap?.docs.length ?? 0;
    final lbData = leaderboardSnap?.data() as Map<String, dynamic>?;
    final leaderboardTotalXp = (lbData?['totalXp'] as num?)?.toInt() ?? 0;
    final leaderboardContestsPlayed =
        (lbData?['contestsPlayed'] as num?)?.toInt() ?? 0;

    // Merge adaptive accuracies into quiz accuracy pool so rings get real data
    final allAccuracies = [...accuracies, ...adaptiveAccSamples];
    final avgQuizFinal = allAccuracies.isEmpty
        ? 0.0
        : allAccuracies.reduce((a, b) => a + b) / allAccuracies.length;

    // Merge adaptive per-topic accuracy into subjectAccuracy for charts
    adaptiveTopicAcc.forEach((topic, acc) {
      subjectAccuracy.putIfAbsent(topic, () => acc);
    });

    final recentQuizAcc = allAccuracies.length <= 12
        ? allAccuracies.reversed.toList()
        : allAccuracies.sublist(allAccuracies.length - 12);

    final summary = PerformanceSummary(
      subjectAccuracy: subjectAccuracy,
      recentQuizAccuracy: recentQuizAcc,
      weekdayActivity: weekly.map((e) => e.round().clamp(0, 24)).toList(),
      teachbackOverallTrend: tbScores,
    );

    // Merge weak/strong topics from quiz_results + adaptive challenge
    final mergedWeakTopics = {
      ...weakTopics,
      ...adaptiveWeakTopics,
      ...adaptiveWeakConceptsAll,
    }.toList();
    final mergedStrongTopics = {
      ...strongTopics,
      ...adaptiveStrongTopics,
    }.toList();

    return StudentAnalyticsAggregate(
      uid: uid,
      totalXp: totalXp,
      streakDays: streakDays,
      estimatedStudyHours:
          double.parse(estimatedStudyHours.toStringAsFixed(2)),
      // Count both quiz_results AND adaptive quiz_sessions as total quiz attempts
      quizAttempts: quizDocs.length + adaptiveDocs.length,
      avgQuizAccuracy: double.parse(avgQuizFinal.toStringAsFixed(3)),
      teachbackSessions: teachDocs.length,
      avgTeachbackConceptual: double.parse(avgConcept.toStringAsFixed(1)),
      avgTeachbackClarity: double.parse(avgClarity.toStringAsFixed(1)),
      avgTeachbackConfidence: double.parse(avgConf.toStringAsFixed(1)),
      contestSessions: contestDocs.length,
      avgContestAccuracy: double.parse(avgContestAcc.toStringAsFixed(3)),
      revivaConceptCount: revivaCount,
      tutorChatSessions: tutorChatSessions,
      leaderboardTotalXp: leaderboardTotalXp,
      leaderboardContestsPlayed: leaderboardContestsPlayed,
      inferredWeakTopics: mergedWeakTopics,
      inferredStrongTopics: mergedStrongTopics,
      recentQuizRows: quizRows,
      teachbackSnippetRows: teachSnippets,
      performanceSummary: summary,
      aggregatedAt: DateTime.now(),
      enrolledSubjects: enrolledSubjects,
      adaptiveSessionCount: adaptiveDocs.length,
      avgAdaptiveAccuracy: double.parse(avgAdaptiveAcc.toStringAsFixed(3)),
      improvementHeadline: improvement.headline,
      improvementSubtitle: improvement.subtitle,
    );
  }

  static String encodeForGeminiPrompt(StudentAnalyticsAggregate a) =>
      const JsonEncoder.withIndent('  ').convert(a.toAnalysisPayload());
}

class _ImprovementFocus {
  const _ImprovementFocus(this.headline, this.subtitle);
  final String headline;
  final String subtitle;
}

_ImprovementFocus _computeImprovementFocus({
  required List<String> enrolledSubjects,
  required List<QueryDocumentSnapshot<Object?>> topicMasteryDocs,
  required List<String> weakTopicIdsFromQuiz,
  required Map<String, double> subjectAccuracy,
  required double avgQuizAccuracy,
  required double avgAdaptiveAccuracy,
  required double avgContestAccuracy,
}) {
  bool areaMatchesEnrollment(String subjectLabel) {
    if (enrolledSubjects.isEmpty) return true;
    final l = subjectLabel.toLowerCase().trim();
    return enrolledSubjects.any((e) => e.toLowerCase().trim() == l);
  }

  var bestScore = -1.0;
  var bestLabel = '';
  var bestMastery = 0.0;
  var bestLastAcc = 0.0;

  for (final d in topicMasteryDocs) {
    final m = d.data() as Map<String, dynamic>?;
    if (m == null) continue;
    final topicId = m['topicId']?.toString() ?? '';
    final entry = AdaptiveTopicCatalog.byId(topicId);
    final label = entry?.subjectLabel ?? '';
    if (!areaMatchesEnrollment(label)) continue;
    final mastery = (m['masteryScore'] as num?)?.toDouble() ?? 0;
    final lastAcc = (m['lastSessionAccuracy'] as num?)?.toDouble() ?? mastery;
    final combined = mastery * 0.55 + lastAcc * 0.45;
    if (bestScore < 0 || combined < bestScore) {
      bestScore = combined;
      bestLabel = entry?.topicName ?? m['topicName']?.toString() ?? topicId;
      bestMastery = mastery;
      bestLastAcc = lastAcc;
    }
  }

  if (bestLabel.isNotEmpty) {
    final pct = (bestMastery * 100).round();
    final lastPct = (bestLastAcc * 100).round();
    return _ImprovementFocus(
      'Focus next on $bestLabel',
      'Adaptive topic mastery is about $pct% (last session accuracy ~$lastPct%). '
      'Replay weak tiers in Adaptive Challenge and review linked quizzes. '
      'Contest avg ${(avgContestAccuracy * 100).round()}% · overall quiz avg ${(avgQuizAccuracy * 100).round()}%.',
    );
  }

  if (weakTopicIdsFromQuiz.isNotEmpty) {
    final sid = weakTopicIdsFromQuiz.first;
    final acc = subjectAccuracy[sid] ?? 0;
    return _ImprovementFocus(
      'Sharpen $sid quizzes',
      'Practice quizzes in this area are averaging ${(acc * 100).round()}%. '
      'Try targeted drills in Adaptive Challenge for matching topics. '
      'Adaptive sessions avg ${(avgAdaptiveAccuracy * 100).round()}%.',
    );
  }

  if (avgAdaptiveAccuracy > 0 && avgAdaptiveAccuracy < 0.55) {
    return _ImprovementFocus(
      'Adaptive sessions need steadier accuracy',
      'Recent Adaptive Challenge runs average ${(avgAdaptiveAccuracy * 100).round()}%. '
      'Slow down on Hard tier questions and review explanations before moving on.',
    );
  }

  if (avgContestAccuracy > 0 && avgContestAccuracy < 0.5) {
    return _ImprovementFocus(
      'Contests — accuracy under pressure',
      'Live contest accuracy is ${(avgContestAccuracy * 100).round()}%. '
      'Warm up with topic quizzes, then rejoin contests for XP.',
    );
  }

  return _ImprovementFocus(
    'Keep the momentum',
    enrolledSubjects.isEmpty
        ? 'Add subjects to your profile, then run Adaptive Challenge and quizzes — '
            'this panel will highlight the weakest enrolled area automatically.'
        : 'Your enrolled areas look balanced. Push depth in Adaptive Challenge '
            'Hard tiers and contests to surface the next improvement target.',
  );
}
