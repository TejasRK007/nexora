import '../models/skill_profile_model.dart';
import '../models/match_model.dart';

/// Smart matching engine that finds compatible peers for skill exchange.
/// Uses a scoring system to rank potential matches.
class MatchingService {
  /// Computes match suggestions for [currentProfile] against [allProfiles].
  /// Returns a list sorted by match score (highest first).
  List<MatchSuggestion> findMatches(
    SkillProfileModel currentProfile,
    List<SkillProfileModel> allProfiles,
  ) {
    final suggestions = <MatchSuggestion>[];

    for (final peer in allProfiles) {
      // Skip self
      if (peer.uid == currentProfile.uid) continue;

      // Calculate what they can teach us (skills they know that we want)
      final theyTeachYou = peer.knownSkillNames
          .where((s) => currentProfile.learningSkillNames.contains(s))
          .toList();

      // Calculate what we can teach them (skills we know that they want)
      final youTeachThem = currentProfile.knownSkillNames
          .where((s) => peer.learningSkillNames.contains(s))
          .toList();

      // Show peer if there is ANY skill overlap in either direction.
      // This ensures users can discover each other during early adoption.
      // Two-way matches get a much higher score in _calculateScore().
      if (theyTeachYou.isEmpty && youTeachThem.isEmpty) continue;

      // Calculate score
      int score = _calculateScore(
        currentProfile: currentProfile,
        peer: peer,
        theyTeachYou: theyTeachYou,
        youTeachThem: youTeachThem,
      );

      // Compute availability overlap
      final overlapDays = _availabilityOverlap(
        currentProfile.availability,
        peer.availability,
      );

      suggestions.add(MatchSuggestion(
        peerId: peer.uid,
        peerName: peer.displayName,
        peerImageUrl: peer.profileImageUrl,
        peerRating: peer.rating,
        peerXp: peer.xp,
        peerStreak: peer.streak,
        peerIsOnline: peer.isOnline,
        theyTeachYou: theyTeachYou,
        youTeachThem: youTeachThem,
        matchScore: score.clamp(0, 100),
        availabilityOverlap: overlapDays,
      ));
    }

    // Sort by score descending
    suggestions.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return suggestions;
  }

  /// Scoring algorithm:
  /// - Exact two-way match (1 skill each direction): 40 base points
  /// - Each additional matching skill: +15 points
  /// - Availability overlap (per day): +3 points
  /// - Peer rating bonus: +rating * 2 (max 10)
  /// - Peer online bonus: +5
  int _calculateScore({
    required SkillProfileModel currentProfile,
    required SkillProfileModel peer,
    required List<String> theyTeachYou,
    required List<String> youTeachThem,
  }) {
    int score = 0;

    // Two-way mutual match: high base score
    if (theyTeachYou.isNotEmpty && youTeachThem.isNotEmpty) {
      score += 40;
    } else {
      // One-way overlap: lower base score but still visible
      score += 15;
    }

    // Additional skills bonus (beyond the first in each direction)
    final extraSkills = (theyTeachYou.length > 1 ? theyTeachYou.length - 1 : 0)
        + (youTeachThem.length > 1 ? youTeachThem.length - 1 : 0);
    score += extraSkills * 15;

    // Availability overlap
    final overlap = _availabilityOverlap(
      currentProfile.availability,
      peer.availability,
    );
    score += overlap * 3;

    // Rating bonus (max 10 pts)
    score += (peer.rating * 2).round().clamp(0, 10);

    // Online bonus
    if (peer.isOnline) score += 5;

    return score;
  }

  /// Count how many days both users are available
  int _availabilityOverlap(
    Map<String, bool> a,
    Map<String, bool> b,
  ) {
    int overlap = 0;
    for (final day in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']) {
      if ((a[day] ?? false) && (b[day] ?? false)) overlap++;
    }
    return overlap;
  }

  /// Filter suggestions by minimum score threshold
  List<MatchSuggestion> filterByMinScore(
    List<MatchSuggestion> suggestions,
    int minScore,
  ) {
    return suggestions.where((s) => s.matchScore >= minScore).toList();
  }

  /// Filter suggestions that match a specific skill the user wants
  List<MatchSuggestion> filterBySkill(
    List<MatchSuggestion> suggestions,
    String skillName,
  ) {
    return suggestions
        .where((s) => s.theyTeachYou.contains(skillName))
        .toList();
  }
}
