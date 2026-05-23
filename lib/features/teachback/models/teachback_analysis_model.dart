/// Nexora TeachBack — Analysis Model
/// Contains the complete AI-generated evaluation of a student's TeachBack response.
class TeachBackAnalysis {
  /// Conceptual correctness + depth combined score (0–100)
  final int conceptualScore;

  /// Clarity of explanation score (0–100)
  final int clarityScore;

  /// Confidence level inferred from explanation (0–100)
  final int confidenceScore;

  /// Mastery tier: 'Beginner' | 'Developing' | 'Intermediate' | 'Advanced' | 'Expert'
  final String masteryLevel;

  /// Things the student explained well
  final List<String> strengths;

  /// Areas with errors or shallow understanding
  final List<String> weaknesses;

  /// Key concepts the student omitted entirely
  final List<String> missingConcepts;

  /// Personalised action items for improvement
  final List<String> improvementSuggestions;

  /// Rich markdown paragraph of AI feedback
  final String aiFeedback;

  /// Misconceptions identified in the explanation
  final List<String> misconceptions;

  const TeachBackAnalysis({
    required this.conceptualScore,
    required this.clarityScore,
    required this.confidenceScore,
    required this.masteryLevel,
    required this.strengths,
    required this.weaknesses,
    required this.missingConcepts,
    required this.improvementSuggestions,
    required this.aiFeedback,
    this.misconceptions = const [],
  });

  /// Compute an overall score as a weighted average.
  double get overallScore =>
      (conceptualScore * 0.5 + clarityScore * 0.25 + confidenceScore * 0.25)
          .clamp(0, 100);

  /// Safe factory: parses AI JSON, falls back gracefully on missing fields.
  factory TeachBackAnalysis.fromMap(Map<String, dynamic> map) {
    int safeInt(dynamic v, [int fallback = 0]) {
      if (v == null) return fallback;
      if (v is int) return v.clamp(0, 100).toInt();
      if (v is double) return v.round().clamp(0, 100).toInt();
      return int.tryParse(v.toString()) ?? fallback;
    }

    List<String> safeList(dynamic v) {
      if (v == null) return [];
      if (v is List) return v.map((e) => e.toString()).toList();
      return [];
    }

    return TeachBackAnalysis(
      conceptualScore: safeInt(map['conceptualScore'], 50),
      clarityScore: safeInt(map['clarityScore'], 50),
      confidenceScore: safeInt(map['confidenceScore'], 50),
      masteryLevel: map['masteryLevel'] as String? ?? 'Developing',
      strengths: safeList(map['strengths']),
      weaknesses: safeList(map['weaknesses']),
      missingConcepts: safeList(map['missingConcepts']),
      improvementSuggestions: safeList(map['improvementSuggestions']),
      aiFeedback: map['aiFeedback'] as String? ?? '',
      misconceptions: safeList(map['misconceptions']),
    );
  }

  Map<String, dynamic> toMap() => {
        'conceptualScore': conceptualScore,
        'clarityScore': clarityScore,
        'confidenceScore': confidenceScore,
        'masteryLevel': masteryLevel,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'missingConcepts': missingConcepts,
        'improvementSuggestions': improvementSuggestions,
        'aiFeedback': aiFeedback,
        'misconceptions': misconceptions,
      };

  /// Returns an icon-appropriate color name for a given mastery level.
  static String masteryEmoji(String level) {
    switch (level.toLowerCase()) {
      case 'beginner':
        return '🌱';
      case 'developing':
        return '🔥';
      case 'intermediate':
        return '⚡';
      case 'advanced':
        return '🚀';
      case 'expert':
        return '🏆';
      default:
        return '📚';
    }
  }
}
