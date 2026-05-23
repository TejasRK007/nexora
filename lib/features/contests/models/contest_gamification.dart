/// Badges, leagues, and lightweight achievement hooks for contests.
///
/// Seasonal rankings / divisions can be backed by Firestore aggregates later.
class ContestGamification {
  ContestGamification._();

  static const String badgeSpeedDemon = 'speed_demon';
  static const String badgeOnFire = 'on_fire';
  static const String badgeSharpshooter = 'sharpshooter';
  static const String badgePodium = 'podium_finisher';

  /// Derive badges from end-of-contest stats (client-side preview).
  static List<String> badgesForStats({
    required int fastestAnswerMs,
    required int secondsPerQuestion,
    required int maxStreak,
    required double accuracy,
    required int rank,
  }) {
    final badges = <String>[];
    final perQMs = secondsPerQuestion * 1000;
    if (perQMs > 0 && fastestAnswerMs > 0 && fastestAnswerMs < perQMs * 0.25) {
      badges.add(badgeSpeedDemon);
    }
    if (maxStreak >= 5) badges.add(badgeOnFire);
    if (accuracy >= 0.9 && accuracy <= 1.0) badges.add(badgeSharpshooter);
    if (rank <= 3) badges.add(badgePodium);
    return badges;
  }

  /// Placeholder league label from total XP bucket.
  static String leagueFromTotalXp(int totalXp) {
    if (totalXp >= 50000) return 'Mythic';
    if (totalXp >= 20000) return 'Diamond';
    if (totalXp >= 8000) return 'Platinum';
    if (totalXp >= 3000) return 'Gold';
    if (totalXp >= 1000) return 'Silver';
    return 'Bronze';
  }
}
