/// Nexora — User Model
/// Represents a student user profile
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? avatarUrl;
  final int xp;
  final int streakDays;
  final String? selectedPath;
  final DateTime createdAt;
  final bool hasCompletedDiagnostic;
  final List<String> selectedSubjects;
  final int totalStudyMinutes;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.xp = 0,
    this.streakDays = 0,
    this.selectedPath,
    required this.createdAt,
    this.hasCompletedDiagnostic = false,
    this.selectedSubjects = const [],
    this.totalStudyMinutes = 0,
  });

  /// Dummy user for development
  static UserModel get dummyUser => UserModel(
        uid: 'user_001',
        name: 'Suchetha',
        email: 'Suchetha@nexora.ai',
        createdAt: DateTime.now(),
        xp: 1500,
        streakDays: 12,
        selectedPath: 'Engineering',
        hasCompletedDiagnostic: false,
        selectedSubjects: ['Mathematics', 'Science', 'English'],
        totalStudyMinutes: 1450,
      );

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'xp': xp,
      'streak': streakDays,
      'selectedPath': selectedPath,
      'createdAt': createdAt.toIso8601String(),
      'hasCompletedDiagnostic': hasCompletedDiagnostic,
      'selectedSubjects': selectedSubjects,
      'totalStudyMinutes': totalStudyMinutes,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      uid: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      avatarUrl: map['avatarUrl'],
      xp: map['xp']?.toInt() ?? 0,
      streakDays: map['streak']?.toInt() ?? map['streakDays']?.toInt() ?? 0,
      selectedPath: map['selectedPath'],
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
      hasCompletedDiagnostic: map['hasCompletedDiagnostic'] ?? false,
      selectedSubjects: List<String>.from(map['selectedSubjects'] ?? []),
      totalStudyMinutes: map['totalStudyMinutes']?.toInt() ?? 0,
    );
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? avatarUrl,
    int? xp,
    int? streakDays,
    String? selectedPath,
    DateTime? createdAt,
    bool? hasCompletedDiagnostic,
    List<String>? selectedSubjects,
    int? totalStudyMinutes,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      selectedPath: selectedPath ?? this.selectedPath,
      createdAt: createdAt ?? this.createdAt,
      hasCompletedDiagnostic: hasCompletedDiagnostic ?? this.hasCompletedDiagnostic,
      selectedSubjects: selectedSubjects ?? this.selectedSubjects,
      totalStudyMinutes: totalStudyMinutes ?? this.totalStudyMinutes,
    );
  }
}
