// Nexora TeachBack — Question Models
// TeachBackQuestion: legacy preset questions (kept for compat)
// TeachBackFollowUpQuestion: AI-generated follow-up after free-form explanation
// TeachBackGeneratedSession: full AI session result with topic + questions

// ── Legacy preset question (kept, not used in new free-form flow) ─────────
class TeachBackQuestion {
  final String id;
  final String subject;
  final String topic;
  final String question;
  final String difficulty;
  final List<String> expectedConcepts;

  const TeachBackQuestion({
    required this.id,
    required this.subject,
    required this.topic,
    required this.question,
    required this.difficulty,
    required this.expectedConcepts,
  });

  factory TeachBackQuestion.fromMap(Map<String, dynamic> map) {
    return TeachBackQuestion(
      id: map['id'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      topic: map['topic'] as String? ?? '',
      question: map['question'] as String? ?? '',
      difficulty: map['difficulty'] as String? ?? 'intermediate',
      expectedConcepts:
          List<String>.from(map['expectedConcepts'] as List<dynamic>? ?? []),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'subject': subject,
        'topic': topic,
        'question': question,
        'difficulty': difficulty,
        'expectedConcepts': expectedConcepts,
      };
}

// ── New free-form flow models ──────────────────────────────────────────────

/// A follow-up question AI generates after hearing the student's explanation.
class TeachBackFollowUpQuestion {
  final String id;
  final String question;
  final String difficulty; // 'easy' | 'medium' | 'hard'

  const TeachBackFollowUpQuestion({
    required this.id,
    required this.question,
    required this.difficulty,
  });

  factory TeachBackFollowUpQuestion.fromMap(
    Map<String, dynamic> map, {
    String fallbackId = '0',
  }) {
    return TeachBackFollowUpQuestion(
      id: map['id']?.toString() ?? fallbackId,
      question: map['question'] as String? ?? '',
      difficulty: map['difficulty'] as String? ?? 'medium',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'question': question,
        'difficulty': difficulty,
      };
}

/// Holds AI output after analysing the student's free-form voice explanation:
/// detected topic + generated follow-up questions.
class TeachBackGeneratedSession {
  final String detectedTopic;
  final String detectedSubject;
  final String initialFeedback;
  final List<TeachBackFollowUpQuestion> questions;

  const TeachBackGeneratedSession({
    required this.detectedTopic,
    required this.detectedSubject,
    required this.initialFeedback,
    required this.questions,
  });

  factory TeachBackGeneratedSession.fromMap(Map<String, dynamic> map) {
    final raw = map['questions'];
    final questions = raw is List
        ? raw
            .asMap()
            .entries
            .map(
              (e) => TeachBackFollowUpQuestion.fromMap(
                e.value as Map<String, dynamic>,
                fallbackId: '${e.key + 1}',
              ),
            )
            .toList()
        : <TeachBackFollowUpQuestion>[];
    return TeachBackGeneratedSession(
      detectedTopic: map['detectedTopic'] as String? ?? 'Unknown Topic',
      detectedSubject: map['detectedSubject'] as String? ?? 'General',
      initialFeedback: map['initialFeedback'] as String? ?? '',
      questions: questions,
    );
  }
}
