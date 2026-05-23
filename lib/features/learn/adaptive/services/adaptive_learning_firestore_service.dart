import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore persistence for adaptive learning (user-scoped document ids).
///
/// Collections (root):
/// - `adaptive_progress/{uid}`
/// - `topic_mastery/{uid}__{topicId}`
/// - `quiz_sessions` (auto id; includes `uid` field for querying)
class AdaptiveLearningFirestoreService {
  AdaptiveLearningFirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  String topicMasteryDocId(String uid, String topicId) => '${uid}__$topicId';

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamAdaptiveProgress(String uid) {
    return _db.collection('adaptive_progress').doc(uid).snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getAdaptiveProgress(String uid) {
    return _db.collection('adaptive_progress').doc(uid).get();
  }

  Future<void> mergeAdaptiveProgress(String uid, Map<String, dynamic> data) {
    return _db.collection('adaptive_progress').doc(uid).set(
          {
            ...data,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getTopicMastery(String uid, String topicId) {
    return _db.collection('topic_mastery').doc(topicMasteryDocId(uid, topicId)).get();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamTopicMastery(String uid, String topicId) {
    return _db.collection('topic_mastery').doc(topicMasteryDocId(uid, topicId)).snapshots();
  }

  Future<void> mergeTopicMastery(String uid, String topicId, Map<String, dynamic> data) {
    return _db.collection('topic_mastery').doc(topicMasteryDocId(uid, topicId)).set(
          {
            ...data,
            'uid': uid,
            'topicId': topicId,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
  }

  Future<DocumentReference<Map<String, dynamic>>> addQuizSession(Map<String, dynamic> session) {
    return _db.collection('quiz_sessions').add({
      ...session,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mirrors [DataRepository.updateProgress] XP path for adaptive rewards.
  Future<void> incrementUserXp(String uid, int delta) async {
    if (delta <= 0) return;
    await _db.collection('users').doc(uid).set(
      {'xp': FieldValue.increment(delta)},
      SetOptions(merge: true),
    );
    await _db.collection('progress').doc(uid).set(
      {
        'xp': FieldValue.increment(delta),
        'lastActivity': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
