import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../contests/models/contest_question_model.dart';
import '../../../contests/services/quiz_api_service.dart';
import '../../../../core/config/api_config.dart';
import '../../../../shared/models/question_model.dart';
import '../models/adaptive_topic_catalog.dart';

/// Loads and normalizes questions from Firestore + QuizAPI (+ future AI sources).
class AdaptiveQuestionPoolService {
  AdaptiveQuestionPoolService(
    this._firestore,
    this._quizApi,
  );

  final FirebaseFirestore _firestore;
  final QuizApiService _quizApi;

  /// Converts a single-answer QuizAPI item into [QuestionModel], or null if unsuitable.
  QuestionModel? fromContestQuestion(
    ContestQuestion q,
    String topicId,
    String conceptTag,
  ) {
    if (q.multipleCorrectAnswers) return null;
    final keys = q.correctKeys;
    if (keys.length != 1) return null;
    final entries = q.answerEntries;
    if (entries.length < 2) return null;
    final correctKey = keys.first;
    final options = entries.map((e) => e.value).toList();
    final correctIndex = entries.indexWhere((e) => e.key == correctKey);
    if (correctIndex < 0) return null;

    QuestionDifficulty diff;
    switch (q.difficulty.toLowerCase()) {
      case 'hard':
        diff = QuestionDifficulty.hard;
        break;
      case 'medium':
        diff = QuestionDifficulty.medium;
        break;
      default:
        diff = QuestionDifficulty.easy;
    }

    return QuestionModel(
      id: 'api_${q.id}',
      subjectId: topicId,
      question: q.question,
      options: options,
      correctIndex: correctIndex,
      explanation: q.explanation ?? 'Great job working through this concept.',
      difficulty: diff,
      topic: conceptTag.isNotEmpty ? conceptTag : q.category,
    );
  }

  Future<List<QuestionModel>> loadFirestoreQuestions(List<String> subjectIds) async {
    try {
      final snap = await _firestore.collection('questions').get();
      return snap.docs
          .map((d) => QuestionModel.fromMap(d.data()))
          .where((q) => subjectIds.contains(q.subjectId))
          .toList();
    } catch (e) {
      debugPrint('[AdaptiveQuestionPoolService] Firestore questions: $e');
      return [];
    }
  }

  Future<List<QuestionModel>> loadQuizApiQuestions({
    required String topicId,
    required String conceptTag,
    required String category,
    required String difficulty,
    List<String>? tags,
    int limit = 12,
  }) async {
    if (!ApiConfig.isQuizApiConfigured) return [];
    try {
      final raw = await _quizApi.fetchQuestions(
        category: category,
        difficulty: difficulty,
        limit: limit,
        tags: tags,
      );
      return raw
          .map((q) => fromContestQuestion(q, topicId, conceptTag))
          .whereType<QuestionModel>()
          .toList();
    } catch (e) {
      debugPrint('[AdaptiveQuestionPoolService] QuizAPI: $e');
      return [];
    }
  }

  /// Topic-aware merge: keyword match on [QuestionModel.topic], plus API fill.
  Future<List<QuestionModel>> buildPool(AdaptiveTopicEntry topic) async {
    final local = await loadFirestoreQuestions(topic.firestoreSubjectIds);
    final topicNameLower = topic.topicName.toLowerCase();
    final conceptLower = topic.concepts.map((c) => c.toLowerCase()).toList();

    bool matchesTopic(QuestionModel q) {
      final t = q.topic.toLowerCase();
      if (t.contains(topicNameLower) || topicNameLower.contains(t)) return true;
      for (final c in conceptLower) {
        if (t.contains(c) || c.contains(t)) return true;
      }
      // OS / SQL topics may not exist in local seed — keep broader pool.
      if (topic.id == 'operating_systems' || topic.id == 'flutter_basics' || topic.id == 'python_core') {
        return true;
      }
      return false;
    }

    var filtered = local.where(matchesTopic).toList();
    if (filtered.length < 6 && local.isNotEmpty) {
      filtered = List.of(local);
    }

    // QuizAPI disabled — use Firestore-only questions to avoid 401 spam.
    // Re-enable when a valid QuizAPI key is available.
    debugPrint('[AdaptiveQuestionPoolService] Pool built: ${filtered.length} questions (Firestore only)');
    return filtered;
  }
}
