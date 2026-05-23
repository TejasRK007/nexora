import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/contest_model.dart';
import '../models/contest_question_model.dart';

/// Outcome of attempting to join a contest room (duplicate-safe).
enum JoinContestOutcome {
  joinedNew,
  rejoined,
  roomFull,
  contestEnded,
  notFound,
}

/// Firestore service for all contest-related operations.
///
/// Collections:
///   contests/                          — metadata + live sync fields
///   contests/{id}/contest_questions/   — cached QuizAPI questions
///   contests/{id}/contest_participants/ — scores, answers, streaks
///   contests/{id}/contest_chat/         — realtime messages & reactions
///   contest_rooms/{contestId}          — lobby / matchmaking mirror
///   contest_results/{id}/participants/{uid}
///   leaderboards/{uid}
///
/// TODO: Move sensitive writes (join caps, scoring) to Cloud Functions for production.
class ContestFirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collection refs ────────────────────────────────────
  CollectionReference get _contests => _db.collection('contests');
  CollectionReference get _contestRooms => _db.collection('contest_rooms');
  CollectionReference get _leaderboards => _db.collection('leaderboards');
  CollectionReference _questions(String contestId) =>
      _contests.doc(contestId).collection('contest_questions');

  CollectionReference _participants(String contestId) =>
      _contests.doc(contestId).collection('contest_participants');

  CollectionReference _chat(String contestId) =>
      _contests.doc(contestId).collection('contest_chat');

  // ── Contests ───────────────────────────────────────────

  /// Create a new contest. Returns the generated document ID.
  Future<String> createContest(ContestModel contest) async {
    try {
      final doc = await _contests.add(contest.toMap());
      final id = doc.id;
      await _contestRooms.doc(id).set({
        'contestId': id,
        'roomCode': contest.roomCode,
        'title': contest.title,
        'status': contest.status.name,
        'type': contest.type.name,
        'createdBy': contest.createdBy,
        'maxParticipants': contest.maxParticipants,
        'currentParticipants': contest.currentParticipants,
        'scheduledAt': Timestamp.fromDate(contest.scheduledAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return id;
    } catch (e) {
      debugPrint('[ContestFirestoreService] createContest error: $e');
      rethrow;
    }
  }

  /// Stream all live + upcoming contests, ordered by scheduledAt.
  Stream<List<ContestModel>> streamAvailableContests() {
    return _contests
        .where('status', whereIn: [
          ContestStatus.upcoming.name,
          ContestStatus.waitingForPlayers.name,
          ContestStatus.countdown.name,
          ContestStatus.live.name,
        ])
        .orderBy('scheduledAt')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) =>
                ContestModel.fromMap(d.data() as Map<String, dynamic>, d.id))
            .toList());
  }

  /// Stream a single contest by ID.
  Stream<ContestModel?> streamContest(String contestId) {
    return _contests.doc(contestId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ContestModel.fromMap(
          doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  /// Update contest status (e.g. countdown → live → ended).
  Future<void> updateContestStatus(
      String contestId, ContestStatus status) async {
    final data = <String, dynamic>{'status': status.name};
    if (status == ContestStatus.live) {
      data['startedAt'] = Timestamp.now();
    } else if (status == ContestStatus.ended) {
      data['endedAt'] = Timestamp.now();
    }
    await _contests.doc(contestId).update(data);
  }

  /// First client entering the live session sets a shared countdown so all
  /// devices stay aligned (Firestore is the source of truth).
  ///
  /// TODO: Prefer Cloud Functions to drive phase transitions in production.
  Future<void> bootstrapLiveSessionIfNeeded({
    required String contestId,
    int countdownSeconds = 5,
  }) async {
    final ref = _contests.doc(contestId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final d = snap.data() as Map<String, dynamic>;
      if (d['countdownEndsAt'] != null) return;
      final st = ContestStatus.fromString(d['status'] ?? '');
      if (st == ContestStatus.ended) return;
      final now = DateTime.now();
      tx.update(ref, {
        'countdownEndsAt':
            Timestamp.fromDate(now.add(Duration(seconds: countdownSeconds))),
        'syncedQuestionIndex': -1,
        'status': ContestStatus.countdown.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(
        _contestRooms.doc(contestId),
        {
          'status': ContestStatus.countdown.name,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  /// Advances global countdown → first question, then question → question,
  /// based on server clock. Safe for multiple clients to call (transactions).
  Future<void> tryAdvanceContestClock(String contestId) async {
    final ref = _contests.doc(contestId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final d = snap.data() as Map<String, dynamic>;
      final status = ContestStatus.fromString(d['status'] ?? '');
      if (status == ContestStatus.ended) return;

      final now = DateTime.now();
      final sq = (d['syncedQuestionIndex'] as num?)?.toInt();
      final cd = d['countdownEndsAt'] as Timestamp?;
      final pe = d['questionEndsAt'] as Timestamp?;
      final qc = (d['questionCount'] as num?)?.toInt() ?? 10;
      final spq = (d['secondsPerQuestion'] as num?)?.toInt() ?? 30;

      // Shared start: countdown finished → question 0
      if ((sq == null || sq == -1) &&
          cd != null &&
          !now.isBefore(cd.toDate())) {
        tx.update(ref, {
          'status': ContestStatus.live.name,
          'syncedQuestionIndex': 0,
          'questionEndsAt':
              Timestamp.fromDate(now.add(Duration(seconds: spq))),
          'startedAt': d['startedAt'] ?? Timestamp.now(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(
          _contestRooms.doc(contestId),
          {
            'status': ContestStatus.live.name,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        return;
      }

      if (status != ContestStatus.live) return;
      if (sq == null || sq < 0) return;
      if (pe == null || now.isBefore(pe.toDate())) return;

      final next = sq + 1;
      if (next >= qc) {
        tx.update(ref, {
          'status': ContestStatus.ended.name,
          'endedAt': Timestamp.now(),
          'syncedQuestionIndex': qc,
          'questionEndsAt': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(
          _contestRooms.doc(contestId),
          {
            'status': ContestStatus.ended.name,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      } else {
        tx.update(ref, {
          'syncedQuestionIndex': next,
          'questionEndsAt':
              Timestamp.fromDate(now.add(Duration(seconds: spq))),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  /// Aligns contest metadata when QuizAPI returns fewer than requested questions.
  Future<void> setQuestionCount(String contestId, int count) async {
    await _contests.doc(contestId).update({
      'questionCount': count,
      'xpReward': count * 20,
    });
    await _contestRooms.doc(contestId).set(
      {'questionCount': count, 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  // ── Questions ──────────────────────────────────────────

  /// Cache fetched questions into Firestore for the contest.
  Future<void> storeQuestions(
      String contestId, List<ContestQuestion> questions) async {
    final batch = _db.batch();
    for (int i = 0; i < questions.length; i++) {
      final ref = _questions(contestId).doc(i.toString().padLeft(3, '0'));
      batch.set(ref, {...questions[i].toJson(), 'index': i});
    }
    await batch.commit();
  }

  /// Fetch cached questions from Firestore (ordered by index).
  Future<List<ContestQuestion>> fetchCachedQuestions(
      String contestId) async {
    final snap = await _questions(contestId).orderBy('index').get();
    return snap.docs
        .map((d) =>
            ContestQuestion.fromJson(d.data() as Map<String, dynamic>))
        .toList();
  }

  // ── Participants ────────────────────────────────────────

  /// Join with transaction — increments [currentParticipants] only for first join.
  Future<JoinContestOutcome> joinContestTransaction(
    String contestId,
    ContestParticipant participant,
  ) async {
    final contestRef = _contests.doc(contestId);
    final partRef = _participants(contestId).doc(participant.uid);

    try {
      return await _db.runTransaction((tx) async {
        final cSnap = await tx.get(contestRef);
        if (!cSnap.exists) return JoinContestOutcome.notFound;
        final data = cSnap.data() as Map<String, dynamic>;
        final status = ContestStatus.fromString(data['status'] ?? '');
        if (status == ContestStatus.ended) {
          return JoinContestOutcome.contestEnded;
        }
        final maxP = (data['maxParticipants'] as num?)?.toInt() ?? 50;
        final current = (data['currentParticipants'] as num?)?.toInt() ?? 0;

        final pSnap = await tx.get(partRef);
        final isNew = !pSnap.exists;
        if (isNew && current >= maxP) {
          return JoinContestOutcome.roomFull;
        }

        if (isNew) {
          tx.update(contestRef, {
            'currentParticipants': FieldValue.increment(1),
          });
        }
        tx.set(partRef, participant.toMap(), SetOptions(merge: true));
        return isNew ? JoinContestOutcome.joinedNew : JoinContestOutcome.rejoined;
      });
    } catch (e) {
      debugPrint('[ContestFirestoreService] joinContestTransaction error: $e');
      rethrow;
    }
  }

  /// @deprecated Prefer [joinContestTransaction].
  Future<void> joinContest(
      String contestId, ContestParticipant participant) async {
    await joinContestTransaction(contestId, participant);
  }

  /// Stream all participants sorted by score desc (live leaderboard).
  Stream<List<ContestParticipant>> streamParticipants(String contestId) {
    return _participants(contestId)
        .orderBy('score', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ContestParticipant.fromMap(
                d.data() as Map<String, dynamic>))
            .toList());
  }

  /// Submit an answer — atomically updates score, streak, answers.
  Future<void> submitAnswer({
    required String contestId,
    required String uid,
    required int questionIndex,
    required String selectedKey,
    required bool isCorrect,
    required int timeTakenMs,
    required int pointsEarned,
  }) async {
    final ref = _participants(contestId).doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final currentStreak = (data['streak'] as int?) ?? 0;
      final newStreak = isCorrect ? currentStreak + 1 : 0;

      tx.update(ref, {
        'score': FieldValue.increment(pointsEarned),
        'correctAnswers': FieldValue.increment(isCorrect ? 1 : 0),
        'totalAnswered': FieldValue.increment(1),
        'streak': newStreak,
        'answers.$questionIndex': selectedKey,
        'answerTimes.$questionIndex': timeTakenMs,
      });
    });
  }

  // ── Leaderboard ────────────────────────────────────────

  /// Update global leaderboard XP for a user.
  Future<void> updateLeaderboardXp(String uid, String name, int xp) async {
    await _leaderboards.doc(uid).set({
      'uid': uid,
      'displayName': name,
      'totalXp': FieldValue.increment(xp),
      'contestsPlayed': FieldValue.increment(1),
      'updatedAt': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  /// Stream global leaderboard top 50.
  Stream<List<Map<String, dynamic>>> streamGlobalLeaderboard() {
    return _leaderboards
        .orderBy('totalXp', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => {'id': d.id, ...(d.data() as Map<String, dynamic>)})
            .toList());
  }

  Future<void> setParticipantXpEarned(
      String contestId, String uid, int xp) async {
    await _participants(contestId).doc(uid).update({'xpEarned': xp});
  }

  /// Persists a per-user contest summary for analytics / seasons.
  Future<void> writeContestParticipantResult({
    required String contestId,
    required String uid,
    required Map<String, dynamic> summary,
  }) async {
    await _db
        .collection('contest_results')
        .doc(contestId)
        .collection('participants')
        .doc(uid)
        .set(summary, SetOptions(merge: true));
  }

  // ── Chat ───────────────────────────────────────────────

  Future<void> sendChatMessage(
      String contestId, ContestChatMessage message) async {
    await _chat(contestId).add(message.toMap());
  }

  Stream<List<ContestChatMessage>> streamChat(String contestId) {
    return _chat(contestId)
        .orderBy('createdAt', descending: false)
        .limitToLast(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ContestChatMessage.fromMap(
                d.data() as Map<String, dynamic>, d.id))
            .toList());
  }
}
