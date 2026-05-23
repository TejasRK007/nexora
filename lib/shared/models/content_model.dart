// Nexora — Content Model
// Represents a learning resource (video, article, quiz)

enum ContentType { video, article, quiz, notes }

class ContentModel {
  final String id;
  final String title;
  final String description;
  final String subjectId;
  final String topic;
  final ContentType type;
  final int durationMinutes;
  final double difficulty; // 0.0 to 1.0
  final bool isRecommended;
  final bool isCompleted;
  final double? rating;

  const ContentModel({
    required this.id,
    required this.title,
    required this.description,
    required this.subjectId,
    required this.topic,
    required this.type,
    this.durationMinutes = 10,
    this.difficulty = 0.5,
    this.isRecommended = false,
    this.isCompleted = false,
    this.rating,
  });

  String get typeLabel {
    switch (type) {
      case ContentType.video:
        return 'Video';
      case ContentType.article:
        return 'Article';
      case ContentType.quiz:
        return 'Quiz';
      case ContentType.notes:
        return 'Notes';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'subjectId': subjectId,
      'topic': topic,
      'type': type.index,
      'durationMinutes': durationMinutes,
      'difficulty': difficulty,
      'isRecommended': isRecommended,
      'isCompleted': isCompleted,
      'rating': rating,
    };
  }

  factory ContentModel.fromMap(Map<String, dynamic> map) {
    return ContentModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      subjectId: map['subjectId'] ?? '',
      topic: map['topic'] ?? '',
      type: ContentType.values[map['type'] ?? 0],
      durationMinutes: map['durationMinutes'] ?? 10,
      difficulty: (map['difficulty'] ?? 0.5).toDouble(),
      isRecommended: map['isRecommended'] ?? false,
      isCompleted: map['isCompleted'] ?? false,
      rating: map['rating'] != null ? (map['rating'] as num).toDouble() : null,
    );
  }
}
