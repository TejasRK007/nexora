/// Model for a quiz question sourced from QuizAPI.
/// Parses the raw API response safely with full null-safety.
class ContestQuestion {
  final String id;
  final String question;
  final Map<String, String?> answers; // answer_a..answer_f
  final Map<String, bool> correctAnswers; // answer_a_correct..
  final bool multipleCorrectAnswers;
  final String? explanation;
  final String category;
  final String difficulty; // Easy | Medium | Hard
  final List<String> tags;

  const ContestQuestion({
    required this.id,
    required this.question,
    required this.answers,
    required this.correctAnswers,
    required this.multipleCorrectAnswers,
    this.explanation,
    required this.category,
    required this.difficulty,
    required this.tags,
  });

  factory ContestQuestion.fromJson(Map<String, dynamic> json) {
    // Parse answers map (keys: answer_a ... answer_f)
    final answersRaw = (json['answers'] as Map<String, dynamic>?) ?? {};
    final answers = <String, String?>{};
    for (final key in ['a', 'b', 'c', 'd', 'e', 'f']) {
      final val = answersRaw['answer_$key'];
      if (val != null && val.toString().isNotEmpty) {
        answers[key] = val.toString();
      }
    }

    // Parse correct answers map
    final correctRaw =
        (json['correct_answers'] as Map<String, dynamic>?) ?? {};
    final correctAnswers = <String, bool>{};
    for (final key in ['a', 'b', 'c', 'd', 'e', 'f']) {
      correctAnswers[key] =
          correctRaw['answer_${key}_correct']?.toString() == 'true';
    }

    // Parse tags
    final rawTags = json['tags'] as List<dynamic>? ?? [];
    final tags = rawTags
        .whereType<Map>()
        .map((t) => t['name']?.toString() ?? '')
        .where((t) => t.isNotEmpty)
        .toList();

    return ContestQuestion(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      answers: answers,
      correctAnswers: correctAnswers,
      multipleCorrectAnswers:
          json['multiple_correct_answers']?.toString() == 'true',
      explanation: json['explanation']?.toString(),
      category: json['category']?.toString() ?? 'General',
      difficulty: _normalizeDifficulty(json['difficulty']?.toString()),
      tags: tags,
    );
  }

  /// The list of correct answer keys for this question.
  List<String> get correctKeys =>
      correctAnswers.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList();

  /// Whether a given answer key is correct.
  bool isCorrect(String key) => correctAnswers[key] == true;

  /// All non-null answer entries as a list of (key, text) pairs.
  List<MapEntry<String, String>> get answerEntries =>
      answers.entries
          .where((e) => e.value != null && e.value!.isNotEmpty)
          .map((e) => MapEntry(e.key, e.value!))
          .toList();

  /// Difficulty multiplier for scoring.
  double get difficultyMultiplier {
    switch (difficulty.toLowerCase()) {
      case 'hard':
        return 2.0;
      case 'medium':
        return 1.5;
      default:
        return 1.0;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'question': question,
        'answers': {
          for (final e in answers.entries) 'answer_${e.key}': e.value,
        },
        'correct_answers': {
          for (final e in correctAnswers.entries)
            'answer_${e.key}_correct': e.value.toString(),
        },
        'multiple_correct_answers': multipleCorrectAnswers.toString(),
        'explanation': explanation,
        'category': category,
        'difficulty': difficulty,
        'tags': tags.map((t) => {'name': t}).toList(),
      };

  static String _normalizeDifficulty(String? raw) {
    if (raw == null) return 'Easy';
    final lower = raw.toLowerCase();
    if (lower == 'hard') return 'Hard';
    if (lower == 'medium') return 'Medium';
    return 'Easy';
  }
}
