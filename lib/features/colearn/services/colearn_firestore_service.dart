import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/skill_profile_model.dart';
import '../models/exchange_request_model.dart';
import '../models/match_model.dart';
import '../models/colearn_chat_message_model.dart';
import '../models/learning_session_model.dart';
import '../models/review_model.dart';

/// Firestore service handling all Colearn data operations.
/// All queries avoid composite indexes to work without manual Firestore setup.
class ColearnFirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collection references ──
  CollectionReference get _skillProfiles => _db.collection('skill_profiles');
  CollectionReference get _exchangeRequests => _db.collection('exchange_requests');
  CollectionReference get _matches => _db.collection('matches');
  CollectionReference get _chats => _db.collection('colearn_chats');
  CollectionReference get _callSessions => _db.collection('call_sessions');
  CollectionReference get _learningSessions => _db.collection('learning_sessions');
  CollectionReference get _reviews => _db.collection('reviews');

  // ══════════════════════════════════════════════════════
  // SKILL PROFILES
  // ══════════════════════════════════════════════════════

  Future<void> saveSkillProfile(SkillProfileModel profile) async {
    try {
      await _skillProfiles.doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
      debugPrint('[ColearnFS] Saved skill profile for ${profile.uid}');
    } catch (e) {
      debugPrint('[ColearnFS] Error saving profile: $e');
      rethrow;
    }
  }

  Future<SkillProfileModel?> getSkillProfile(String uid) async {
    try {
      final doc = await _skillProfiles.doc(uid).get();
      if (!doc.exists) return null;
      return SkillProfileModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    } catch (e) {
      debugPrint('[ColearnFS] Error getting profile: $e');
      return null;
    }
  }

  Stream<SkillProfileModel?> streamSkillProfile(String uid) {
    return _skillProfiles.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return SkillProfileModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  /// Get all profiles as a one-shot future (for matching engine)
  Future<List<SkillProfileModel>> getAllSkillProfiles() async {
    try {
      final snap = await _skillProfiles.get();
      return snap.docs
          .map((doc) => SkillProfileModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('[ColearnFS] Error getting all profiles: $e');
      return [];
    }
  }

  Stream<List<SkillProfileModel>> streamAllSkillProfiles() {
    return _skillProfiles.snapshots().map((snap) => snap.docs
        .map((doc) => SkillProfileModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  Future<void> updateOnlineStatus(String uid, bool isOnline) async {
    try {
      await _skillProfiles.doc(uid).update({
        'isOnline': isOnline,
        'lastSeen': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('[ColearnFS] Error updating online status: $e');
    }
  }

  // ══════════════════════════════════════════════════════
  // EXCHANGE REQUESTS
  // ══════════════════════════════════════════════════════

  Future<String> createExchangeRequest(ExchangeRequestModel request) async {
    try {
      final doc = await _exchangeRequests.add(request.toMap());
      debugPrint('[ColearnFS] Created exchange request ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('[ColearnFS] Error creating request: $e');
      rethrow;
    }
  }

  Future<void> updateRequestStatus(String requestId, ExchangeRequestStatus status) async {
    try {
      await _exchangeRequests.doc(requestId).update({'status': status.name});
      debugPrint('[ColearnFS] Updated request $requestId to ${status.name}');
    } catch (e) {
      debugPrint('[ColearnFS] Error updating request: $e');
    }
  }

  /// Stream incoming requests that are pending or accepted (active exchanges).
  /// Single where clause — no composite index needed.
  Stream<List<ExchangeRequestModel>> streamIncomingRequests(String uid) {
    return _exchangeRequests
        .where('receiverId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => ExchangeRequestModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          // Show pending (need action) and accepted (active exchanges)
          .where((r) =>
              r.status == ExchangeRequestStatus.pending ||
              r.status == ExchangeRequestStatus.accepted)
          .toList();
      // Sort: pending first, then by date descending
      list.sort((a, b) {
        final aScore = a.status == ExchangeRequestStatus.pending ? 0 : 1;
        final bScore = b.status == ExchangeRequestStatus.pending ? 0 : 1;
        if (aScore != bScore) return aScore.compareTo(bScore);
        return b.createdAt.compareTo(a.createdAt);
      });
      return list;
    });
  }

  /// Stream outgoing requests — single where clause, filter/sort in-memory.
  Stream<List<ExchangeRequestModel>> streamOutgoingRequests(String uid) {
    return _exchangeRequests
        .where('senderId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => ExchangeRequestModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // ══════════════════════════════════════════════════════
  // MATCHES
  // ══════════════════════════════════════════════════════

  Future<String> createMatch(MatchModel match) async {
    try {
      final doc = await _matches.add(match.toMap());
      debugPrint('[ColearnFS] Created match ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('[ColearnFS] Error creating match: $e');
      rethrow;
    }
  }

  /// Stream active matches — single arrayContains, filter status in memory.
  Stream<List<MatchModel>> streamUserMatches(String uid) {
    return _matches
        .where('userIds', arrayContains: uid)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => MatchModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .where((m) => m.status == MatchStatus.active)
            .toList());
  }

  Future<void> updateMatchStatus(String matchId, MatchStatus status) async {
    await _matches.doc(matchId).update({'status': status.name});
  }

  // ══════════════════════════════════════════════════════
  // CHAT
  // ══════════════════════════════════════════════════════

  /// Create a chat session from a raw map (avoids type mismatch).
  Future<String> createChatSessionFromMap(Map<String, dynamic> data) async {
    try {
      final doc = await _chats.add(data);
      debugPrint('[ColearnFS] Created chat session ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('[ColearnFS] Error creating chat session: $e');
      rethrow;
    }
  }

  Future<String> createChatSession(ColearnChatSession session) async {
    return createChatSessionFromMap(session.toMap());
  }

  Future<void> sendMessage(String chatId, ColearnChatMessageModel message) async {
    try {
      final batch = _db.batch();
      // Add message
      final msgRef = _chats.doc(chatId).collection('messages').doc();
      batch.set(msgRef, message.toMap());
      // Update session metadata
      batch.update(_chats.doc(chatId), {
        'lastMessage': message.content,
        'lastMessageAt': Timestamp.now(),
      });
      await batch.commit();
    } catch (e) {
      debugPrint('[ColearnFS] Error sending message: $e');
      rethrow;
    }
  }

  Stream<List<ColearnChatMessageModel>> streamMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ColearnChatMessageModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Stream user chats — single arrayContains, sort in memory. No composite index.
  Stream<List<ColearnChatSession>> streamUserChats(String uid) {
    return _chats
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => ColearnChatSession.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) {
        final aTime = a.lastMessageAt ?? DateTime(2000);
        final bTime = b.lastMessageAt ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  Future<void> markMessagesAsRead(String chatId, String uid) async {
    try {
      // Simple approach: get all unread, filter in memory
      final allMsgs = await _chats.doc(chatId).collection('messages')
          .where('isRead', isEqualTo: false)
          .get();
      final batch = _db.batch();
      for (final doc in allMsgs.docs) {
        final data = doc.data();
        if (data['senderId'] != uid) {
          batch.update(doc.reference, {'isRead': true});
        }
      }
      batch.update(_chats.doc(chatId), {'unreadCount.$uid': 0});
      await batch.commit();
    } catch (e) {
      debugPrint('[ColearnFS] Error marking messages read: $e');
    }
  }

  // ══════════════════════════════════════════════════════
  // CALL SESSIONS
  // ══════════════════════════════════════════════════════

  Future<String> createCallSession(Map<String, dynamic> data) async {
    final doc = await _callSessions.add(data);
    return doc.id;
  }

  Future<void> endCallSession(String callId, int durationSeconds) async {
    await _callSessions.doc(callId).update({
      'endedAt': Timestamp.now(),
      'duration': durationSeconds,
    });
  }

  // ══════════════════════════════════════════════════════
  // LEARNING SESSIONS
  // ══════════════════════════════════════════════════════

  Future<String> createLearningSession(LearningSessionModel session) async {
    final doc = await _learningSessions.add(session.toMap());
    return doc.id;
  }

  Future<void> updateLearningSession(String sessionId, Map<String, dynamic> updates) async {
    await _learningSessions.doc(sessionId).update(updates);
  }

  /// Stream user sessions — single arrayContains, sort in memory.
  Stream<List<LearningSessionModel>> streamUserSessions(String uid) {
    return _learningSessions
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => LearningSessionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
      return list;
    });
  }

  // ══════════════════════════════════════════════════════
  // REVIEWS
  // ══════════════════════════════════════════════════════

  Future<void> submitReview(ReviewModel review) async {
    await _reviews.add(review.toMap());
    // Update the reviewee's average rating
    try {
      final allReviews = await _reviews.where('revieweeId', isEqualTo: review.revieweeId).get();
      if (allReviews.docs.isNotEmpty) {
        double totalRating = 0;
        for (final doc in allReviews.docs) {
          final r = ReviewModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          totalRating += r.overallRating;
        }
        final avgRating = totalRating / allReviews.docs.length;
        await _skillProfiles.doc(review.revieweeId).update({'rating': avgRating});
      }
    } catch (e) {
      debugPrint('[ColearnFS] Error updating rating: $e');
    }
  }

  /// Stream reviews — single where, sort in memory.
  Stream<List<ReviewModel>> streamReviewsForUser(String uid) {
    return _reviews
        .where('revieweeId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => ReviewModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }
}
