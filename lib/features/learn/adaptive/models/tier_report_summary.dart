import '../../../../shared/models/question_model.dart';

/// Report card after completing a difficulty tier (Easy or Medium) before unlocking the next.
class TierReportSummary {
  final QuestionDifficulty completedTier;
  final int correct;
  final int total;
  final double accuracy;
  final int xpEarnedInTier;
  final List<String> weakConcepts;
  final List<String> strengths;

  const TierReportSummary({
    required this.completedTier,
    required this.correct,
    required this.total,
    required this.accuracy,
    required this.xpEarnedInTier,
    required this.weakConcepts,
    required this.strengths,
  });

  String get nextTierLabel {
    switch (completedTier) {
      case QuestionDifficulty.easy:
        return 'Medium';
      case QuestionDifficulty.medium:
        return 'Hard';
      case QuestionDifficulty.hard:
        return 'Done';
    }
  }
}
