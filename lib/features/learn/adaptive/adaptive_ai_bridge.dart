import '../../../../shared/models/question_model.dart';

/// Hook for future Gemini / OpenRouter personalized generation.
/// Keep implementations side-effect free from the core engine.
abstract class AdaptiveAiQuestionSource {
  Future<List<QuestionModel>> generateQuestions({
    required String topicId,
    required String topicName,
    required List<String> weakConcepts,
    required QuestionDifficulty difficulty,
    int count = 3,
  });
}

/// Default no-op implementation until API keys and safety policies are wired.
class NoOpAdaptiveAiQuestionSource implements AdaptiveAiQuestionSource {
  @override
  Future<List<QuestionModel>> generateQuestions({
    required String topicId,
    required String topicName,
    required List<String> weakConcepts,
    required QuestionDifficulty difficulty,
    int count = 3,
  }) async =>
      [];
}
