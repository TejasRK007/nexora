import '../models/contest_question_model.dart';

/// Pure scoring helpers for live contests (speed, streak, difficulty, consistency).
class ContestScoring {
  ContestScoring._();

  /// Points for a single question submission.
  static int pointsForAnswer({
    required bool isCorrect,
    required int timeTakenMs,
    required int secondsPerQuestion,
    required ContestQuestion question,
    required int streakBeforeThisAnswer,
    required int correctSoFar,
    required int answeredSoFar,
  }) {
    if (!isCorrect) return 0;

    final base = (100 * question.difficultyMultiplier).round();
    final maxMs = (secondsPerQuestion * 1000).clamp(1, 600000);
    final speedRatio = ((maxMs - timeTakenMs) / maxMs).clamp(0.0, 1.0);
    final speedBonus = (50 * speedRatio).round();

    final streakMult = 1.0 + (streakBeforeThisAnswer.clamp(0, 10) * 0.05);
    final streakFlat = (streakBeforeThisAnswer * 5).clamp(0, 50);

    final accuracy = answeredSoFar <= 0
        ? 1.0
        : (correctSoFar / answeredSoFar).clamp(0.0, 1.0);
    final consistencyBonus =
        answeredSoFar >= 2 ? (accuracy * 15).round().clamp(0, 15) : 0;

    final raw = (base + speedBonus + streakFlat + consistencyBonus) * streakMult;
    return raw.round().clamp(0, 100000);
  }

  /// XP granted after a contest (bounded by contest reward cap).
  static int xpAfterContest({
    required int finalScore,
    required int contestXpCap,
    required int correctAnswers,
    required int totalAnswered,
    required int bestRank,
  }) {
    final acc =
        totalAnswered == 0 ? 0.0 : correctAnswers / totalAnswered;
    var xp = 40 + (finalScore ~/ 8) + (acc * 30).round();
    if (bestRank == 1) xp += 50;
    if (bestRank == 2) xp += 30;
    if (bestRank == 3) xp += 15;
    return xp.clamp(10, contestXpCap <= 0 ? 500 : contestXpCap);
  }
}
