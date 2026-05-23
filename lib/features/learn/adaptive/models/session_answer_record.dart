import '../../../../shared/models/question_model.dart';

/// One graded interaction — feeds the adaptive engine and Firestore analytics.
class SessionAnswerRecord {
  final String questionId;
  final String conceptTag;
  final QuestionDifficulty difficulty;
  final bool correct;
  final int responseTimeMs;
  final double confidenceSample;

  const SessionAnswerRecord({
    required this.questionId,
    required this.conceptTag,
    required this.difficulty,
    required this.correct,
    required this.responseTimeMs,
    required this.confidenceSample,
  });

  Map<String, dynamic> toMap() => {
        'questionId': questionId,
        'conceptTag': conceptTag,
        'difficulty': difficulty.name,
        'correct': correct,
        'responseTimeMs': responseTimeMs,
        'confidenceSample': confidenceSample,
      };
}
