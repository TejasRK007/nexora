/// Nexora — Subject Model
class SubjectModel {
  final String id;
  final String name;
  final String icon;
  final double masteryScore; // 0.0 to 1.0
  final int totalLessons;
  final int completedLessons;
  final int studyMinutes;
  final String color; // hex string for subject accent

  const SubjectModel({
    required this.id,
    required this.name,
    required this.icon,
    this.masteryScore = 0.0,
    this.totalLessons = 0,
    this.completedLessons = 0,
    this.studyMinutes = 0,
    this.color = '#C8FF00',
  });

  double get progressPercent =>
      totalLessons > 0 ? completedLessons / totalLessons : 0.0;

  SubjectModel copyWith({
    String? id,
    String? name,
    String? icon,
    double? masteryScore,
    int? totalLessons,
    int? completedLessons,
    int? studyMinutes,
    String? color,
  }) {
    return SubjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      masteryScore: masteryScore ?? this.masteryScore,
      totalLessons: totalLessons ?? this.totalLessons,
      completedLessons: completedLessons ?? this.completedLessons,
      studyMinutes: studyMinutes ?? this.studyMinutes,
      color: color ?? this.color,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'masteryScore': masteryScore,
      'totalLessons': totalLessons,
      'completedLessons': completedLessons,
      'studyMinutes': studyMinutes,
      'color': color,
    };
  }

  factory SubjectModel.fromMap(Map<String, dynamic> map) {
    return SubjectModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      icon: map['icon'] ?? 'menu_book',
      masteryScore: (map['masteryScore'] ?? 0.0).toDouble(),
      totalLessons: map['totalLessons'] ?? 0,
      completedLessons: map['completedLessons'] ?? 0,
      studyMinutes: map['studyMinutes'] ?? 0,
      color: map['color'] ?? '#C8FF00',
    );
  }
}
