import 'package:cloud_firestore/cloud_firestore.dart';

// ══════════════════════════════════════════════════════════
// Contest Type
// ══════════════════════════════════════════════════════════
enum ContestType {
  mcqBattle,
  technicalQuiz,
  aptitudeChallenge,
  rapidFire,
  topicBased,
  aiEnhanced;

  String get label {
    switch (this) {
      case ContestType.mcqBattle:
        return 'MCQ Battle';
      case ContestType.technicalQuiz:
        return 'Technical Quiz';
      case ContestType.aptitudeChallenge:
        return 'Aptitude Challenge';
      case ContestType.rapidFire:
        return 'Rapid Fire';
      case ContestType.topicBased:
        return 'Topic Contest';
      case ContestType.aiEnhanced:
        return 'AI Learning Battle';
    }
  }

  String get emoji {
    switch (this) {
      case ContestType.mcqBattle:
        return '⚔️';
      case ContestType.technicalQuiz:
        return '💻';
      case ContestType.aptitudeChallenge:
        return '🧠';
      case ContestType.rapidFire:
        return '⚡';
      case ContestType.topicBased:
        return '📚';
      case ContestType.aiEnhanced:
        return '🤖';
    }
  }

  static ContestType fromString(String v) => ContestType.values.firstWhere(
        (e) => e.name == v,
        orElse: () => ContestType.mcqBattle,
      );
}

// ══════════════════════════════════════════════════════════
// Contest Status
// ══════════════════════════════════════════════════════════
enum ContestStatus {
  upcoming,
  waitingForPlayers,
  countdown,
  live,
  ended;

  static ContestStatus fromString(String v) =>
      ContestStatus.values.firstWhere(
        (e) => e.name == v,
        orElse: () => ContestStatus.upcoming,
      );
}

// ══════════════════════════════════════════════════════════
// Contest Model
// ══════════════════════════════════════════════════════════
class ContestModel {
  final String id;
  final String title;
  final String description;
  final ContestType type;
  final ContestStatus status;
  final String category; // QuizAPI category
  final String difficulty;
  final int questionCount;
  final int secondsPerQuestion;
  final int maxParticipants;
  final int currentParticipants;
  final int xpReward;
  final DateTime scheduledAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final String createdBy; // uid
  final String roomCode; // 6-char join code

  /// Firestore live sync: `-1` = global countdown, `0..n-1` = active question.
  final int? syncedQuestionIndex;
  final DateTime? countdownEndsAt;
  final DateTime? questionEndsAt;

  const ContestModel({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.status,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    required this.secondsPerQuestion,
    required this.maxParticipants,
    required this.currentParticipants,
    required this.xpReward,
    required this.scheduledAt,
    this.startedAt,
    this.endedAt,
    required this.createdBy,
    required this.roomCode,
    this.syncedQuestionIndex,
    this.countdownEndsAt,
    this.questionEndsAt,
  });

  bool get isFull => currentParticipants >= maxParticipants;
  bool get isLive => status == ContestStatus.live;
  bool get hasEnded => status == ContestStatus.ended;

  bool get isGlobalCountdown =>
      syncedQuestionIndex == -1 && countdownEndsAt != null;

  bool get isSessionComplete =>
      hasEnded ||
      (syncedQuestionIndex != null &&
          syncedQuestionIndex! >= questionCount);

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'type': type.name,
        'status': status.name,
        'category': category,
        'difficulty': difficulty,
        'questionCount': questionCount,
        'secondsPerQuestion': secondsPerQuestion,
        'maxParticipants': maxParticipants,
        'currentParticipants': currentParticipants,
        'xpReward': xpReward,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
        'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
        'createdBy': createdBy,
        'roomCode': roomCode,
        if (syncedQuestionIndex != null) 'syncedQuestionIndex': syncedQuestionIndex,
        if (countdownEndsAt != null)
          'countdownEndsAt': Timestamp.fromDate(countdownEndsAt!),
        if (questionEndsAt != null)
          'questionEndsAt': Timestamp.fromDate(questionEndsAt!),
      };

  factory ContestModel.fromMap(Map<String, dynamic> map, String id) {
    return ContestModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      type: ContestType.fromString(map['type'] ?? ''),
      status: ContestStatus.fromString(map['status'] ?? ''),
      category: map['category'] ?? 'Linux',
      difficulty: map['difficulty'] ?? 'Easy',
      questionCount: map['questionCount']?.toInt() ?? 10,
      secondsPerQuestion: map['secondsPerQuestion']?.toInt() ?? 30,
      maxParticipants: map['maxParticipants']?.toInt() ?? 50,
      currentParticipants: map['currentParticipants']?.toInt() ?? 0,
      xpReward: map['xpReward']?.toInt() ?? 100,
      scheduledAt: map['scheduledAt'] != null
          ? (map['scheduledAt'] as Timestamp).toDate()
          : DateTime.now(),
      startedAt: map['startedAt'] != null
          ? (map['startedAt'] as Timestamp).toDate()
          : null,
      endedAt: map['endedAt'] != null
          ? (map['endedAt'] as Timestamp).toDate()
          : null,
      createdBy: map['createdBy'] ?? '',
      roomCode: map['roomCode'] ?? '',
      syncedQuestionIndex: map['syncedQuestionIndex'] is num
          ? (map['syncedQuestionIndex'] as num).toInt()
          : null,
      countdownEndsAt: map['countdownEndsAt'] != null
          ? (map['countdownEndsAt'] as Timestamp).toDate()
          : null,
      questionEndsAt: map['questionEndsAt'] != null
          ? (map['questionEndsAt'] as Timestamp).toDate()
          : null,
    );
  }
}

// ══════════════════════════════════════════════════════════
// Participant Model
// ══════════════════════════════════════════════════════════
class ContestParticipant {
  final String uid;
  final String displayName;
  final int score;
  final int correctAnswers;
  final int totalAnswered;
  final int streak;
  final int rank;
  final int xpEarned;
  final bool isOnline;
  final DateTime joinedAt;
  /// Map of questionIndex → selected answer key ('a','b',...)
  final Map<String, String> answers;
  /// Map of questionIndex → milliseconds taken
  final Map<String, int> answerTimes;

  const ContestParticipant({
    required this.uid,
    required this.displayName,
    required this.score,
    required this.correctAnswers,
    required this.totalAnswered,
    required this.streak,
    required this.rank,
    required this.xpEarned,
    required this.isOnline,
    required this.joinedAt,
    required this.answers,
    required this.answerTimes,
  });

  double get accuracy =>
      totalAnswered == 0 ? 0 : correctAnswers / totalAnswered;

  factory ContestParticipant.initial(String uid, String name) =>
      ContestParticipant(
        uid: uid,
        displayName: name,
        score: 0,
        correctAnswers: 0,
        totalAnswered: 0,
        streak: 0,
        rank: 0,
        xpEarned: 0,
        isOnline: true,
        joinedAt: DateTime.now(),
        answers: {},
        answerTimes: {},
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'score': score,
        'correctAnswers': correctAnswers,
        'totalAnswered': totalAnswered,
        'streak': streak,
        'rank': rank,
        'xpEarned': xpEarned,
        'isOnline': isOnline,
        'joinedAt': Timestamp.fromDate(joinedAt),
        'answers': answers,
        'answerTimes': answerTimes,
      };

  factory ContestParticipant.fromMap(Map<String, dynamic> map) {
    return ContestParticipant(
      uid: map['uid'] ?? '',
      displayName: map['displayName'] ?? '',
      score: map['score']?.toInt() ?? 0,
      correctAnswers: map['correctAnswers']?.toInt() ?? 0,
      totalAnswered: map['totalAnswered']?.toInt() ?? 0,
      streak: map['streak']?.toInt() ?? 0,
      rank: map['rank']?.toInt() ?? 0,
      xpEarned: map['xpEarned']?.toInt() ?? 0,
      isOnline: map['isOnline'] ?? false,
      joinedAt: map['joinedAt'] != null
          ? (map['joinedAt'] as Timestamp).toDate()
          : DateTime.now(),
      answers: Map<String, String>.from(map['answers'] ?? {}),
      answerTimes: Map<String, int>.from(map['answerTimes'] ?? {}),
    );
  }

  ContestParticipant copyWith({
    int? score,
    int? correctAnswers,
    int? totalAnswered,
    int? streak,
    int? rank,
    int? xpEarned,
    bool? isOnline,
    Map<String, String>? answers,
    Map<String, int>? answerTimes,
  }) =>
      ContestParticipant(
        uid: uid,
        displayName: displayName,
        score: score ?? this.score,
        correctAnswers: correctAnswers ?? this.correctAnswers,
        totalAnswered: totalAnswered ?? this.totalAnswered,
        streak: streak ?? this.streak,
        rank: rank ?? this.rank,
        xpEarned: xpEarned ?? this.xpEarned,
        isOnline: isOnline ?? this.isOnline,
        joinedAt: joinedAt,
        answers: answers ?? this.answers,
        answerTimes: answerTimes ?? this.answerTimes,
      );
}

// ══════════════════════════════════════════════════════════
// Contest Chat Message
// ══════════════════════════════════════════════════════════
class ContestChatMessage {
  final String id;
  final String uid;
  final String displayName;
  final String text;
  final String? emoji;
  final DateTime createdAt;

  const ContestChatMessage({
    required this.id,
    required this.uid,
    required this.displayName,
    required this.text,
    this.emoji,
    required this.createdAt,
  });

  factory ContestChatMessage.fromMap(Map<String, dynamic> map, String id) =>
      ContestChatMessage(
        id: id,
        uid: map['uid'] ?? '',
        displayName: map['displayName'] ?? '',
        text: map['text'] ?? '',
        emoji: map['emoji'],
        createdAt: map['createdAt'] != null
            ? (map['createdAt'] as Timestamp).toDate()
            : DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'text': text,
        'emoji': emoji,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
