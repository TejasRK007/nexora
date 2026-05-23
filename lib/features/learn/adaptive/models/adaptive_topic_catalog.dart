import 'package:flutter/material.dart';

/// A selectable learning topic — not tied to career streams (PU / Medical / Engineering).
class AdaptiveTopicEntry {
  final String id;
  final String subjectLabel;
  final String topicName;
  final IconData icon;
  final List<String> concepts;
  /// Firestore `questions.subjectId` values to pull local items from.
  final List<String> firestoreSubjectIds;
  /// QuizAPI category name (see [QuizApiService.categoryMap]); empty = mixed/general.
  final String quizApiCategory;
  final List<String>? quizApiTags;

  const AdaptiveTopicEntry({
    required this.id,
    required this.subjectLabel,
    required this.topicName,
    required this.icon,
    required this.concepts,
    required this.firestoreSubjectIds,
    this.quizApiCategory = '',
    this.quizApiTags,
  });
}

/// Curated topic graph — expand via Firestore CMS or remote config later.
class AdaptiveTopicCatalog {
  AdaptiveTopicCatalog._();

  static const List<AdaptiveTopicEntry> all = [
    AdaptiveTopicEntry(
      id: 'algebra',
      subjectLabel: 'Mathematics',
      topicName: 'Algebra',
      icon: Icons.functions_rounded,
      concepts: ['Linear equations', 'Polynomials', 'Factoring'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: '',
    ),
    AdaptiveTopicEntry(
      id: 'trigonometry',
      subjectLabel: 'Mathematics',
      topicName: 'Trigonometry',
      icon: Icons.waves_rounded,
      concepts: ['Identities', 'Unit circle', 'Triangles'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: '',
    ),
    AdaptiveTopicEntry(
      id: 'calculus_basics',
      subjectLabel: 'Mathematics',
      topicName: 'Calculus basics',
      icon: Icons.area_chart_rounded,
      concepts: ['Limits', 'Derivatives', 'Integrals intro'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: '',
    ),
    AdaptiveTopicEntry(
      id: 'probability_stats',
      subjectLabel: 'Mathematics',
      topicName: 'Probability & statistics',
      icon: Icons.pie_chart_rounded,
      concepts: ['Distributions', 'Median/mean', 'Combinatorics'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: '',
    ),
    AdaptiveTopicEntry(
      id: 'thermodynamics',
      subjectLabel: 'Science',
      topicName: 'Thermodynamics',
      icon: Icons.whatshot_rounded,
      concepts: ['Laws of thermodynamics', 'Heat engines', 'Entropy intro'],
      firestoreSubjectIds: ['science'],
      quizApiCategory: 'General',
    ),
    AdaptiveTopicEntry(
      id: 'electricity_magnetism',
      subjectLabel: 'Science',
      topicName: 'Electricity & magnetism',
      icon: Icons.bolt_rounded,
      concepts: ['Circuits', 'Fields', 'Ohm\'s law'],
      firestoreSubjectIds: ['science'],
      quizApiCategory: 'Network',
    ),
    AdaptiveTopicEntry(
      id: 'operating_systems',
      subjectLabel: 'Computer science',
      topicName: 'Operating systems',
      icon: Icons.memory_rounded,
      concepts: ['Processes', 'Memory', 'Scheduling', 'I/O'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: 'Linux',
      quizApiTags: ['Linux'],
    ),
    AdaptiveTopicEntry(
      id: 'flutter_basics',
      subjectLabel: 'Programming',
      topicName: 'Flutter basics',
      icon: Icons.code_rounded,
      concepts: ['Widgets', 'State', 'Layout', 'Async'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: 'Code',
    ),
    AdaptiveTopicEntry(
      id: 'sql_data',
      subjectLabel: 'Data',
      topicName: 'SQL & data',
      icon: Icons.storage_rounded,
      concepts: ['SELECT', 'JOINs', 'Indexes'],
      firestoreSubjectIds: ['science'],
      quizApiCategory: 'SQL',
    ),
    AdaptiveTopicEntry(
      id: 'python_core',
      subjectLabel: 'Programming',
      topicName: 'Python core',
      icon: Icons.code_rounded,
      concepts: ['Types', 'Functions', 'Collections'],
      firestoreSubjectIds: ['math'],
      quizApiCategory: 'Python',
    ),
  ];

  static AdaptiveTopicEntry? byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }

  static Map<String, List<AdaptiveTopicEntry>> groupedBySubject() {
    final map = <String, List<AdaptiveTopicEntry>>{};
    for (final t in all) {
      map.putIfAbsent(t.subjectLabel, () => []).add(t);
    }
    return map;
  }
}
