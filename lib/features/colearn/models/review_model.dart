import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a post-session peer review.
/// Stored in `reviews/{reviewId}`.
class ReviewModel {
  final String id;
  final String reviewerId;
  final String revieweeId;
  final String sessionId;
  final int communication;
  final int teachingQuality;
  final int punctuality;
  final int collaboration;
  final String? comment;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.reviewerId,
    required this.revieweeId,
    required this.sessionId,
    this.communication = 0,
    this.teachingQuality = 0,
    this.punctuality = 0,
    this.collaboration = 0,
    this.comment,
    required this.createdAt,
  });

  double get overallRating =>
      (communication + teachingQuality + punctuality + collaboration) / 4.0;

  Map<String, dynamic> toMap() => {
        'reviewerId': reviewerId,
        'revieweeId': revieweeId,
        'sessionId': sessionId,
        'communication': communication,
        'teachingQuality': teachingQuality,
        'punctuality': punctuality,
        'collaboration': collaboration,
        'comment': comment,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ReviewModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ReviewModel(
      id: documentId,
      reviewerId: map['reviewerId'] ?? '',
      revieweeId: map['revieweeId'] ?? '',
      sessionId: map['sessionId'] ?? '',
      communication: map['communication']?.toInt() ?? 0,
      teachingQuality: map['teachingQuality']?.toInt() ?? 0,
      punctuality: map['punctuality']?.toInt() ?? 0,
      collaboration: map['collaboration']?.toInt() ?? 0,
      comment: map['comment'],
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  ReviewModel copyWith({
    String? id, String? reviewerId, String? revieweeId, String? sessionId,
    int? communication, int? teachingQuality, int? punctuality, int? collaboration,
    String? comment, DateTime? createdAt,
  }) {
    return ReviewModel(
      id: id ?? this.id, reviewerId: reviewerId ?? this.reviewerId,
      revieweeId: revieweeId ?? this.revieweeId, sessionId: sessionId ?? this.sessionId,
      communication: communication ?? this.communication,
      teachingQuality: teachingQuality ?? this.teachingQuality,
      punctuality: punctuality ?? this.punctuality,
      collaboration: collaboration ?? this.collaboration,
      comment: comment ?? this.comment, createdAt: createdAt ?? this.createdAt,
    );
  }
}
