import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../shared/models/question_model.dart';
import '../models/adaptive_topic_catalog.dart';
import '../models/mastery_tier.dart';
import '../models/session_answer_record.dart';
import '../models/tier_report_summary.dart';
import '../services/adaptive_engine_service.dart';
import '../services/adaptive_learning_firestore_service.dart';
import '../services/adaptive_question_pool_service.dart';

/// Three-level quiz: Easy → (report) → Medium → (report) → Hard, with minimum score per tier.
class AdaptiveQuizProvider extends ChangeNotifier {
  AdaptiveQuizProvider(this._engine, this._fs, this._poolService);

  final AdaptiveEngineService _engine;
  final AdaptiveLearningFirestoreService _fs;
  final AdaptiveQuestionPoolService _poolService;

  /// Questions in each difficulty block before evaluating pass/fail.
  static const int questionsPerTier = 5;

  /// Minimum fraction of correct answers required to unlock the next tier (e.g. 0.6 = 60%).
  static const double minimumPassRate = 0.6;

  final _uuid = const Uuid();

  bool isLoading = false;
  String? errorMessage;

  AdaptiveTopicEntry? activeTopic;
  List<QuestionModel> pool = [];

  /// Locked difficulty for the active tier (Easy, then Medium, then Hard).
  QuestionDifficulty sessionDifficulty = QuestionDifficulty.easy;

  /// How many questions in the current tier (may be < [questionsPerTier] if pool is thin).
  int tierTarget = questionsPerTier;

  int answeredInTier = 0;
  int correctInTier = 0;
  int _tierRecordStartIndex = 0;
  int _xpAtTierStart = 0;

  QuestionModel? currentQuestion;

  /// Total across entire run (all tiers).
  int answered = 0;
  int correctCount = 0;
  int sessionXp = 0;

  final List<SessionAnswerRecord> records = [];
  final List<Map<String, dynamic>> tierResults = [];

  final Map<String, int> wrongByConcept = {};
  final Map<String, int> correctByConcept = {};
  String? _reinforceConcept;

  bool showingTierReport = false;
  TierReportSummary? tierReportSummary;

  bool sessionFailed = false;
  QuestionDifficulty? failedAtTier;
  int? failedTierCorrect;
  int? failedTierTotal;

  bool sessionComplete = false;
  String? sessionId;

  // Final summary (after Hard tier success)
  double sessionAccuracy = 0;
  double sessionConfidenceMean = 0;
  List<String> summaryStrengths = [];
  List<String> summaryWeak = [];
  List<String> summaryRecommendations = [];
  List<int> sessionLatencies = [];
  MasteryTier? sessionEndingMasteryTier;
  double sessionEndingMasteryScore = 0;

  String? _uid;

  Future<void> startSession({
    required String uid,
    required AdaptiveTopicEntry topic,
  }) async {
    _uid = uid;
    isLoading = true;
    errorMessage = null;
    sessionComplete = false;
    sessionFailed = false;
    failedAtTier = null;
    failedTierCorrect = null;
    failedTierTotal = null;
    showingTierReport = false;
    tierReportSummary = null;
    records.clear();
    tierResults.clear();
    answered = 0;
    correctCount = 0;
    sessionXp = 0;
    pool = [];
    currentQuestion = null;
    sessionDifficulty = QuestionDifficulty.easy;
    answeredInTier = 0;
    correctInTier = 0;
    wrongByConcept.clear();
    correctByConcept.clear();
    _reinforceConcept = null;
    sessionEndingMasteryTier = null;
    sessionEndingMasteryScore = 0;
    activeTopic = topic;
    sessionId = _uuid.v4();
    notifyListeners();

    try {
      pool = await _poolService.buildPool(topic);
      if (pool.isEmpty) {
        errorMessage =
            'No questions found for this topic. Check your connection, QuizAPI key, or Firestore seed data.';
        isLoading = false;
        notifyListeners();
        return;
      }
      _beginTier();
      _pickInitialQuestion();
      isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('[AdaptiveQuizProvider] startSession: $e');
      errorMessage = 'Could not start adaptive session. Please try again.';
      isLoading = false;
      notifyListeners();
    }
  }

  int _computeTierTarget(QuestionDifficulty tier) {
    final n = pool.where((q) => q.difficulty == tier).length;
    if (n <= 0) return 0;
    return n < questionsPerTier ? n : questionsPerTier;
  }

  void _beginTier() {
    _tierRecordStartIndex = records.length;
    answeredInTier = 0;
    correctInTier = 0;
    _reinforceConcept = null;
    tierTarget = _computeTierTarget(sessionDifficulty);
    _xpAtTierStart = sessionXp;
    if (tierTarget <= 0) {
      errorMessage =
          'No ${sessionDifficulty.name} questions available for this topic.';
    }
  }

  Future<void> submitAnswer(
    int optionIndex, {
    required int responseTimeMs,
  }) async {
    if (sessionComplete ||
        sessionFailed ||
        showingTierReport ||
        currentQuestion == null ||
        _uid == null) {
      return;
    }
    if (tierTarget <= 0) return;

    final q = currentQuestion!;
    final latency = responseTimeMs.clamp(0, 600000);
    final correct = optionIndex == q.correctIndex;
    final conf = _engine.blendConfidenceSample(
      correct: correct,
      responseTimeMs: latency,
    );

    if (correct) {
      correctCount++;
      correctInTier++;
      correctByConcept[q.topic] = (correctByConcept[q.topic] ?? 0) + 1;
      sessionXp += 8 + sessionDifficulty.index * 6;
    } else {
      wrongByConcept[q.topic] = (wrongByConcept[q.topic] ?? 0) + 1;
      _reinforceConcept = q.topic;
    }

    records.add(
      SessionAnswerRecord(
        questionId: q.id,
        conceptTag: q.topic,
        difficulty: q.difficulty,
        correct: correct,
        responseTimeMs: latency,
        confidenceSample: conf,
      ),
    );
    sessionLatencies.add(latency);
    answered++;
    answeredInTier++;

    if (answeredInTier < tierTarget) {
      await _pickNextQuestion();
      notifyListeners();
      return;
    }

    // Tier finished — evaluate pass
    final pass = (correctInTier / tierTarget) >= minimumPassRate;
    tierResults.add({
      'tier': sessionDifficulty.name,
      'correct': correctInTier,
      'total': tierTarget,
      'passed': pass,
      'minimumRequired': minimumPassRate,
    });

    if (!pass) {
      sessionFailed = true;
      failedAtTier = sessionDifficulty;
      failedTierCorrect = correctInTier;
      failedTierTotal = tierTarget;
      currentQuestion = null;
      await _persistTierFailure();
      notifyListeners();
      return;
    }

    if (sessionDifficulty == QuestionDifficulty.hard) {
      currentQuestion = null;
      await _finishSession();
      notifyListeners();
      return;
    }

    // Passed Easy or Medium — save progress then show report
    final slice = records.sublist(_tierRecordStartIndex);
    tierReportSummary = _buildTierReport(slice, sessionDifficulty);
    showingTierReport = true;
    currentQuestion = null;
    await _persistTierPass();
    notifyListeners();
  }

  TierReportSummary _buildTierReport(
    List<SessionAnswerRecord> slice,
    QuestionDifficulty tier,
  ) {
    final correct = slice.where((r) => r.correct).length;
    final wrongMap = <String, int>{};
    final rightMap = <String, int>{};
    for (final r in slice) {
      if (r.correct) {
        rightMap[r.conceptTag] = (rightMap[r.conceptTag] ?? 0) + 1;
      } else {
        wrongMap[r.conceptTag] = (wrongMap[r.conceptTag] ?? 0) + 1;
      }
    }
    final strengths = _engine.inferStrengths(rightMap, wrongMap);
    final weak = _engine.rankedWeakConcepts(wrongMap);
    final acc = slice.isEmpty ? 0.0 : correct / slice.length;
    return TierReportSummary(
      completedTier: tier,
      correct: correct,
      total: slice.length,
      accuracy: acc,
      xpEarnedInTier: sessionXp - _xpAtTierStart,
      weakConcepts: weak,
      strengths: strengths,
    );
  }

  void continueAfterTierReport() {
    if (!showingTierReport || tierReportSummary == null) return;
    showingTierReport = false;
    tierReportSummary = null;

    switch (sessionDifficulty) {
      case QuestionDifficulty.easy:
        sessionDifficulty = QuestionDifficulty.medium;
        break;
      case QuestionDifficulty.medium:
        sessionDifficulty = QuestionDifficulty.hard;
        break;
      case QuestionDifficulty.hard:
        break;
    }

    _beginTier();
    if (tierTarget <= 0) {
      errorMessage = 'No ${sessionDifficulty.name} questions available.';
      notifyListeners();
      return;
    }
    _pickInitialQuestion();
    notifyListeners();
  }

  Future<void> retryAfterFailure() async {
    final uid = _uid;
    final topic = activeTopic;
    if (uid == null || topic == null) return;
    await startSession(uid: uid, topic: topic);
  }

  Future<void> _pickNextQuestion() async {
    final concept = _reinforceConcept;
    _reinforceConcept = null;
    currentQuestion = _pickQuestion(preferredConcept: concept);
    if (currentQuestion == null) {
      errorMessage = 'Ran out of questions for this tier.';
      notifyListeners();
    }
  }

  void _pickInitialQuestion() {
    currentQuestion = _pickQuestion(preferredConcept: null);
  }

  QuestionModel? _pickQuestion({String? preferredConcept}) {
    final used = records.map((r) => r.questionId).toSet();
    var list =
        pool
            .where(
              (q) => !used.contains(q.id) && q.difficulty == sessionDifficulty,
            )
            .toList();
    if (list.isEmpty) {
      list = pool.where((q) => !used.contains(q.id)).toList();
    }
    if (list.isEmpty) return null;
    if (preferredConcept != null && preferredConcept.isNotEmpty) {
      final primed =
          list
              .where(
                (q) => q.topic.toLowerCase() == preferredConcept.toLowerCase(),
              )
              .toList();
      if (primed.isNotEmpty) list = primed;
    } else if (wrongByConcept.isNotEmpty) {
      final topWrong =
          wrongByConcept.entries
              .reduce((a, b) => a.value >= b.value ? a : b)
              .key;
      final primed =
          list
              .where(
                (q) => q.topic.toLowerCase().contains(topWrong.toLowerCase()),
              )
              .toList();
      if (primed.isNotEmpty) list = primed;
    }
    list.shuffle();
    return list.first;
  }

  /// Saves a partial session snapshot after passing Easy or Medium tier.
  /// This fires the quiz_sessions Firestore listener → analytics refresh.
  Future<void> _persistTierPass() async {
    final uid = _uid;
    final topic = activeTopic;
    if (uid == null || topic == null) return;

    final tierAcc = answeredInTier > 0
        ? correctInTier / answeredInTier
        : 0.0;

    try {
      await _fs.addQuizSession({
        'sessionId': sessionId,
        'topicId': topic.id,
        'topicName': topic.topicName,
        'uid': uid,
        'outcome': 'tier_passed',
        'completedTier': sessionDifficulty.name,
        'correct': correctInTier,
        'answered': answeredInTier,
        'accuracy': tierAcc,
        'weakConcepts':
            wrongByConcept.keys.take(5).toList(),
        'xpGained': sessionXp,
        'tierResults': List.from(tierResults),
      });
      debugPrint('[AdaptiveQuizProvider] tier pass persisted → ${sessionDifficulty.name}');
    } catch (e) {
      debugPrint('[AdaptiveQuizProvider] persist tier pass: $e');
    }
  }

  Future<void> _persistTierFailure() async {
    final uid = _uid;
    final topic = activeTopic;
    if (uid == null || topic == null) return;

    sessionAccuracy = answered == 0 ? 0 : correctCount / answered;
    sessionConfidenceMean =
        records.isEmpty
            ? 0
            : records.map((r) => r.confidenceSample).reduce((a, b) => a + b) /
                records.length;

    try {
      await _fs.addQuizSession({
        'sessionId': sessionId,
        'topicId': topic.id,
        'topicName': topic.topicName,
        'uid': uid,
        'outcome': 'tier_failed',
        'failedTier': failedAtTier?.name,
        'failedCorrect': failedTierCorrect,
        'failedTotal': failedTierTotal,
        'minimumPassRate': minimumPassRate,
        'answered': answered,
        'correct': correctCount,
        'tierResults': tierResults,
        'xpGained': sessionXp,
      });
      if (sessionXp > 0) {
        await _fs.incrementUserXp(uid, (sessionXp * 0.25).round());
      }
    } catch (e) {
      debugPrint('[AdaptiveQuizProvider] persist failure: $e');
    }
  }

  Future<void> _finishSession() async {
    if (sessionComplete) return;
    sessionComplete = true;
    final uid = _uid;
    final topic = activeTopic;
    if (uid == null || topic == null) {
      notifyListeners();
      return;
    }

    sessionAccuracy = answered == 0 ? 0 : correctCount / answered;
    sessionConfidenceMean =
        records.isEmpty
            ? 0
            : records.map((r) => r.confidenceSample).reduce((a, b) => a + b) /
                records.length;

    summaryStrengths = _engine.inferStrengths(correctByConcept, wrongByConcept);
    summaryWeak = _engine.rankedWeakConcepts(wrongByConcept);
    summaryRecommendations = _engine.buildRecommendations(
      weakConcepts: summaryWeak,
      endDifficulty: QuestionDifficulty.hard,
      sessionAccuracy: sessionAccuracy,
    );

    final hardAttempts =
        records.where((r) => r.difficulty == QuestionDifficulty.hard).length;
    final hardCorrect =
        records
            .where((r) => r.difficulty == QuestionDifficulty.hard && r.correct)
            .length;
    final hardBonus = _engine.hardQuestionBonus(
      hardCorrect: hardCorrect,
      hardAttempted: hardAttempts,
    );

    double prior = 0;
    DocumentSnapshot<Map<String, dynamic>>? priorDoc;
    try {
      priorDoc = await _fs.getTopicMastery(uid, topic.id);
      prior = (priorDoc.data()?['masteryScore'] as num?)?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('[AdaptiveQuizProvider] mastery read: $e');
    }

    final merged = _engine.mergeMasteryScore(
      prior01: prior,
      sessionAccuracy01: sessionAccuracy,
      hardBonus: hardBonus,
    );
    sessionEndingMasteryScore = merged;
    sessionEndingMasteryTier = MasteryTier.fromScore(merged);

    try {
      final pace = _engine.paceLabel(sessionLatencies);

      await _fs.addQuizSession({
        'sessionId': sessionId,
        'topicId': topic.id,
        'topicName': topic.topicName,
        'uid': uid,
        'outcome': 'completed_all_tiers',
        'answered': answered,
        'correct': correctCount,
        'accuracy': sessionAccuracy,
        'confidenceMean': sessionConfidenceMean,
        'pace': pace,
        'difficultyEnd': QuestionDifficulty.hard.name,
        'tierResults': tierResults,
        'answers': records.map((e) => e.toMap()).toList(),
        'weakConcepts': summaryWeak,
        'xpGained': sessionXp,
      });

      final prevHistory = priorDoc?.data()?['difficultyHistory'];
      final hist = <String>[
        ...(prevHistory is List
            ? prevHistory.map((e) => e.toString()).toList()
            : <String>[]),
      ];
      hist.add(QuestionDifficulty.hard.name);
      if (hist.length > 24) hist.removeRange(0, hist.length - 24);

      await _fs.mergeTopicMastery(uid, topic.id, {
        'masteryScore': merged,
        'weakConcepts': summaryWeak,
        'difficultyHistory': hist,
        'lastSessionAccuracy': sessionAccuracy,
        'lastSessionAt': DateTime.now().toIso8601String(),
      });

      final prog = await _fs.getAdaptiveProgress(uid);
      final prevTrend = prog.data()?['confidenceTrend'];
      var trend = <double>[
        ...(prevTrend is List
            ? prevTrend.map((e) => (e as num).toDouble()).toList()
            : <double>[]),
      ];
      trend.add(sessionConfidenceMean);
      if (trend.length > 12) trend = trend.sublist(trend.length - 12);

      final prevStreak = (prog.data()?['adaptiveStreak'] as num?)?.toInt() ?? 0;
      final newStreak = sessionAccuracy >= minimumPassRate ? prevStreak + 1 : 0;

      await _fs.mergeAdaptiveProgress(uid, {
        'adaptiveStreak': newStreak,
        'adaptiveXp': FieldValue.increment(sessionXp),
        'lastSessionConfidence': sessionConfidenceMean,
        'confidenceTrend': trend,
        'learningPace': pace,
      });

      await _fs.incrementUserXp(uid, sessionXp);
    } catch (e) {
      debugPrint('[AdaptiveQuizProvider] persist: $e');
    }

    notifyListeners();
  }
}
