import 'adaptive_topic_catalog.dart';

/// Maps Firestore `users.selectedSubjects` (onboarding names) to adaptive catalog [AdaptiveTopicEntry.subjectLabel].
class AdaptiveEnrollmentMatcher {
  AdaptiveEnrollmentMatcher._();

  /// Whether a single enrolled subject string should expose this quiz topic.
  static bool topicMatchesEnrollment(AdaptiveTopicEntry topic, String userSubject) {
    final u = userSubject.toLowerCase().trim();
    if (u.isEmpty) return false;
    if (u == topic.subjectLabel.toLowerCase()) return true;

    switch (topic.subjectLabel) {
      case 'Mathematics':
        return u.contains('math') ||
            u.contains('algebra') ||
            u.contains('calculus') ||
            u.contains('trigonometry') ||
            u.contains('statistics') ||
            u.contains('accountancy') ||
            u.contains('accounting') ||
            u.contains('economics') ||
            u.contains('engg');
      case 'Science':
        return u.contains('physic') ||
            u.contains('chemis') ||
            u.contains('biolog') ||
            u == 'science' ||
            u.contains('thermo') ||
            u.contains('electric') ||
            u.contains('magnet') ||
            u.contains('digit') ||
            u.contains('mechanic') ||
            u.contains('signal') ||
            u.contains('anatomy') ||
            u.contains('patho') ||
            u.contains('physiology') ||
            u.contains('forensic') ||
            u.contains('microbio') ||
            u.contains('pharma') ||
            u.contains('pharmacology') ||
            u.contains('medicine') ||
            u.contains('surgery') ||
            u.contains('community') ||
            u.contains('biochemistry');
      case 'Computer science':
        return u.contains('computer') ||
            u.contains('dbms') ||
            u.contains('database') ||
            u.contains('operating') ||
            u.contains('network') ||
            u.contains('linux') ||
            u.contains(' os') ||
            u == 'os' ||
            u.contains('network');
      case 'Programming':
        return u.contains('program') ||
            u.contains('python') ||
            u.contains('oop') ||
            u.contains('object') ||
            u.contains('dsa') ||
            u.contains('structure') ||
            u.contains('algorithm') ||
            u.contains('flutter') ||
            u.contains('theory of comp') ||
            u.contains('toc');
      case 'Data':
        return u.contains('sql') || u.contains('data');
      default:
        return false;
    }
  }

  static bool isTopicVisible(AdaptiveTopicEntry topic, List<String> enrolledSubjects) {
    if (enrolledSubjects.isEmpty) return false;
    return enrolledSubjects.any((s) => topicMatchesEnrollment(topic, s));
  }

  /// Catalog subject labels (e.g. Mathematics, Science) that have at least one visible topic.
  static List<String> visibleSubjectLabels(List<String> enrolledSubjects) {
    if (enrolledSubjects.isEmpty) return [];
    final grouped = AdaptiveTopicCatalog.groupedBySubject();
    final out = <String>[];
    for (final label in grouped.keys) {
      final topics = grouped[label]!;
      if (topics.any((t) => isTopicVisible(t, enrolledSubjects))) {
        out.add(label);
      }
    }
    return out;
  }

  /// Whether this catalog label is already covered by current enrollments (no need to add the label literally).
  static bool labelCoveredByEnrollment(String catalogSubjectLabel, List<String> enrolledSubjects) {
    final topics = AdaptiveTopicCatalog.groupedBySubject()[catalogSubjectLabel];
    if (topics == null || topics.isEmpty) return false;
    return topics.any((t) => isTopicVisible(t, enrolledSubjects));
  }
}
