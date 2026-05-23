import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the proficiency level for a skill
enum ProficiencyLevel {
  beginner,
  intermediate,
  advanced,
  expert;

  String get label {
    switch (this) {
      case ProficiencyLevel.beginner:
        return 'Beginner';
      case ProficiencyLevel.intermediate:
        return 'Intermediate';
      case ProficiencyLevel.advanced:
        return 'Advanced';
      case ProficiencyLevel.expert:
        return 'Expert';
    }
  }

  static ProficiencyLevel fromString(String value) {
    return ProficiencyLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ProficiencyLevel.beginner,
    );
  }
}

/// A single skill entry with its proficiency level
class SkillEntry {
  final String skillName;
  final ProficiencyLevel proficiency;

  const SkillEntry({
    required this.skillName,
    this.proficiency = ProficiencyLevel.beginner,
  });

  Map<String, dynamic> toMap() => {
        'skillName': skillName,
        'proficiency': proficiency.name,
      };

  factory SkillEntry.fromMap(Map<String, dynamic> map) => SkillEntry(
        skillName: map['skillName'] ?? '',
        proficiency: ProficiencyLevel.fromString(map['proficiency'] ?? 'beginner'),
      );

  SkillEntry copyWith({String? skillName, ProficiencyLevel? proficiency}) =>
      SkillEntry(
        skillName: skillName ?? this.skillName,
        proficiency: proficiency ?? this.proficiency,
      );
}

/// Full skill profile for a user in the Colearn system.
/// Stored in the `skill_profiles/{uid}` collection.
class SkillProfileModel {
  final String uid;
  final String displayName;
  final List<SkillEntry> knownSkills;
  final List<SkillEntry> learningSkills;
  final List<String> interests;
  final Map<String, bool> availability; // {mon, tue, wed, thu, fri, sat, sun}
  final String bio;
  final String? profileImageUrl;
  final double rating;
  final int streak;
  final int xp;
  final bool isOnline;
  final DateTime? lastSeen;
  final int completedExchanges;
  final int learningHours;

  const SkillProfileModel({
    required this.uid,
    required this.displayName,
    this.knownSkills = const [],
    this.learningSkills = const [],
    this.interests = const [],
    this.availability = const {},
    this.bio = '',
    this.profileImageUrl,
    this.rating = 0.0,
    this.streak = 0,
    this.xp = 0,
    this.isOnline = false,
    this.lastSeen,
    this.completedExchanges = 0,
    this.learningHours = 0,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'knownSkills': knownSkills.map((s) => s.toMap()).toList(),
        'learningSkills': learningSkills.map((s) => s.toMap()).toList(),
        'interests': interests,
        'availability': availability,
        'bio': bio,
        'profileImageUrl': profileImageUrl,
        'rating': rating,
        'streak': streak,
        'xp': xp,
        'isOnline': isOnline,
        'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
        'completedExchanges': completedExchanges,
        'learningHours': learningHours,
      };

  factory SkillProfileModel.fromMap(Map<String, dynamic> map, String documentId) {
    return SkillProfileModel(
      uid: documentId,
      displayName: map['displayName'] ?? '',
      knownSkills: (map['knownSkills'] as List<dynamic>?)
              ?.map((e) => SkillEntry.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      learningSkills: (map['learningSkills'] as List<dynamic>?)
              ?.map((e) => SkillEntry.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      interests: List<String>.from(map['interests'] ?? []),
      availability: Map<String, bool>.from(map['availability'] ?? {}),
      bio: map['bio'] ?? '',
      profileImageUrl: map['profileImageUrl'],
      rating: (map['rating'] ?? 0).toDouble(),
      streak: map['streak']?.toInt() ?? 0,
      xp: map['xp']?.toInt() ?? 0,
      isOnline: map['isOnline'] ?? false,
      lastSeen: map['lastSeen'] != null
          ? (map['lastSeen'] as Timestamp).toDate()
          : null,
      completedExchanges: map['completedExchanges']?.toInt() ?? 0,
      learningHours: map['learningHours']?.toInt() ?? 0,
    );
  }

  SkillProfileModel copyWith({
    String? uid,
    String? displayName,
    List<SkillEntry>? knownSkills,
    List<SkillEntry>? learningSkills,
    List<String>? interests,
    Map<String, bool>? availability,
    String? bio,
    String? profileImageUrl,
    double? rating,
    int? streak,
    int? xp,
    bool? isOnline,
    DateTime? lastSeen,
    int? completedExchanges,
    int? learningHours,
  }) {
    return SkillProfileModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      knownSkills: knownSkills ?? this.knownSkills,
      learningSkills: learningSkills ?? this.learningSkills,
      interests: interests ?? this.interests,
      availability: availability ?? this.availability,
      bio: bio ?? this.bio,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      rating: rating ?? this.rating,
      streak: streak ?? this.streak,
      xp: xp ?? this.xp,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      completedExchanges: completedExchanges ?? this.completedExchanges,
      learningHours: learningHours ?? this.learningHours,
    );
  }

  /// Convenience: list of known skill names
  List<String> get knownSkillNames =>
      knownSkills.map((s) => s.skillName).toList();

  /// Convenience: list of learning skill names
  List<String> get learningSkillNames =>
      learningSkills.map((s) => s.skillName).toList();

  /// Average rating rounded to 1 decimal
  String get ratingDisplay => rating.toStringAsFixed(1);
}
