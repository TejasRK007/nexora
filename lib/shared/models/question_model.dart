// Nexora — Question Model
// Used for diagnostic quizzes and adaptive assessments

enum QuestionDifficulty { easy, medium, hard }

class QuestionModel {
  final String id;
  final String subjectId;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final QuestionDifficulty difficulty;
  final String topic;

  const QuestionModel({
    required this.id,
    required this.subjectId,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.difficulty,
    required this.topic,
  });

  String get correctAnswer => options[correctIndex];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'question': question,
      'options': options,
      'correctIndex': correctIndex,
      'explanation': explanation,
      'difficulty': difficulty.index,
      'topic': topic,
    };
  }

  factory QuestionModel.fromMap(Map<String, dynamic> map) {
    return QuestionModel(
      id: map['id'] ?? '',
      subjectId: map['subjectId'] ?? '',
      question: map['question'] ?? '',
      options: List<String>.from(map['options'] ?? []),
      correctIndex: map['correctIndex'] ?? 0,
      explanation: map['explanation'] ?? '',
      difficulty: QuestionDifficulty.values[map['difficulty'] ?? 1],
      topic: map['topic'] ?? '',
    );
  }
}

class QuizResultModel {
  final String subjectId;
  final int totalQuestions;
  final int correctAnswers;
  final int easyCorrect;
  final int mediumCorrect;
  final int hardCorrect;
  final Duration timeTaken;
  final double masteryScore; // 0.0 to 1.0

  const QuizResultModel({
    required this.subjectId,
    required this.totalQuestions,
    required this.correctAnswers,
    this.easyCorrect = 0,
    this.mediumCorrect = 0,
    this.hardCorrect = 0,
    required this.timeTaken,
    required this.masteryScore,
  });

  double get scorePercent =>
      totalQuestions > 0 ? correctAnswers / totalQuestions : 0.0;

  String get grade {
    final pct = scorePercent * 100;
    if (pct >= 90) return 'A+';
    if (pct >= 80) return 'A';
    if (pct >= 70) return 'B';
    if (pct >= 60) return 'C';
    if (pct >= 50) return 'D';
    return 'F';
  }
}
