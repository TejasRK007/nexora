/// Discrete mastery band for a topic — derived from longitudinal adaptive signals.
enum MasteryTier {
  beginner,
  developing,
  intermediate,
  advanced,
  mastered;

  static MasteryTier fromScore(double mastery01) {
    final v = mastery01.clamp(0.0, 1.0);
    if (v >= 0.85) return MasteryTier.mastered;
    if (v >= 0.6) return MasteryTier.advanced;
    if (v >= 0.4) return MasteryTier.intermediate;
    if (v >= 0.2) return MasteryTier.developing;
    return MasteryTier.beginner;
  }
}

extension MasteryTierX on MasteryTier {
  String get label {
    switch (this) {
      case MasteryTier.beginner:
        return 'Beginner';
      case MasteryTier.developing:
        return 'Developing';
      case MasteryTier.intermediate:
        return 'Intermediate';
      case MasteryTier.advanced:
        return 'Advanced';
      case MasteryTier.mastered:
        return 'Mastered';
    }
  }

  double get minScore {
    switch (this) {
      case MasteryTier.beginner:
        return 0;
      case MasteryTier.developing:
        return 0.2;
      case MasteryTier.intermediate:
        return 0.4;
      case MasteryTier.advanced:
        return 0.6;
      case MasteryTier.mastered:
        return 0.85;
    }
  }
}
