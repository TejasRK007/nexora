/// Lightweight aggregates for charts (subject scores, trends).
class PerformanceSummary {
  /// subjectId -> average accuracy 0–1
  final Map<String, double> subjectAccuracy;

  /// Last N quiz accuracy samples (oldest → newest) for sparkline
  final List<double> recentQuizAccuracy;

  /// Rolling counts: study events per weekday index 0=Mon
  final List<int> weekdayActivity;

  /// TeachBack overall scores (0–100) recent first
  final List<double> teachbackOverallTrend;

  const PerformanceSummary({
    this.subjectAccuracy = const {},
    this.recentQuizAccuracy = const [],
    this.weekdayActivity = const [],
    this.teachbackOverallTrend = const [],
  });

  factory PerformanceSummary.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const PerformanceSummary();
    return PerformanceSummary(
      subjectAccuracy: Map<String, double>.from(
        (map['subjectAccuracy'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
            ) ??
            {},
      ),
      recentQuizAccuracy: (map['recentQuizAccuracy'] as List?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          const [],
      weekdayActivity: (map['weekdayActivity'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          List<int>.filled(7, 0),
      teachbackOverallTrend: (map['teachbackOverallTrend'] as List?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() => {
        'subjectAccuracy': subjectAccuracy,
        'recentQuizAccuracy': recentQuizAccuracy,
        'weekdayActivity': weekdayActivity,
        'teachbackOverallTrend': teachbackOverallTrend,
      };
}
