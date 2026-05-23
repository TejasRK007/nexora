import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/contest_model.dart';
import '../services/contest_firestore_service.dart';
import '../services/quiz_api_service.dart';

/// Manages the contest browse/lobby screen:
/// - Lists available contests
/// - Creates quick contests
/// - Handles joining by room code
class ContestProvider extends ChangeNotifier {
  final ContestFirestoreService _service;
  final QuizApiService _quizApi;

  List<ContestModel> _contests = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _contestSub;

  ContestProvider(this._service, this._quizApi);

  List<ContestModel> get contests => _contests;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<ContestModel> get liveContests =>
      _contests.where((c) => c.status == ContestStatus.live).toList();

  List<ContestModel> get upcomingContests =>
      _contests.where((c) => c.status == ContestStatus.upcoming).toList();

  List<ContestModel> get waitingContests => _contests
      .where((c) => c.status == ContestStatus.waitingForPlayers)
      .toList();

  // ── Stream ─────────────────────────────────────────────

  void startListening() {
    _contestSub?.cancel();
    _contestSub = _service.streamAvailableContests().listen(
      (list) {
        _contests = list;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load contests: $e';
        notifyListeners();
      },
    );
  }

  void stopListening() {
    _contestSub?.cancel();
  }

  // ── Create quick contest ───────────────────────────────

  /// Creates a new contest with randomised questions from QuizAPI.
  Future<String?> createQuickContest({
    required String title,
    required ContestType type,
    required String category,
    required String difficulty,
    required int questionCount,
    required int secondsPerQuestion,
    required String createdBy,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final roomCode = _generateRoomCode();
      final contest = ContestModel(
        id: '',
        title: title,
        description: '${type.label} · $category · $difficulty',
        type: type,
        status: ContestStatus.waitingForPlayers,
        category: category,
        difficulty: difficulty,
        questionCount: questionCount,
        secondsPerQuestion: secondsPerQuestion,
        maxParticipants: 50,
        currentParticipants: 0,
        xpReward: questionCount * 20,
        scheduledAt: DateTime.now(),
        createdBy: createdBy,
        roomCode: roomCode,
      );

      final contestId = await _service.createContest(contest);

      // Pre-fetch and cache questions
      final questions = await _quizApi.fetchQuestions(
        category: category,
        difficulty: difficulty,
        limit: questionCount,
      );
      if (questions.isNotEmpty) {
        await _service.storeQuestions(contestId, questions);
        await _service.setQuestionCount(contestId, questions.length);
      }

      _isLoading = false;
      notifyListeners();
      return contestId;
    } on StateError catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      debugPrint('[ContestProvider] createQuickContest: $e');
      return null;
    } catch (e) {
      _error = 'Failed to create contest: $e';
      _isLoading = false;
      notifyListeners();
      debugPrint('[ContestProvider] createQuickContest error: $e');
      return null;
    }
  }

  /// Find a contest by room code.
  Future<ContestModel?> findByRoomCode(String code) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('contests')
          .where('roomCode', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      final d = snap.docs.first;
      return ContestModel.fromMap(d.data(), d.id);
    } catch (e) {
      debugPrint('[ContestProvider] findByRoomCode error: $e');
      return null;
    }
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = DateTime.now().millisecondsSinceEpoch;
    return List.generate(6, (i) => chars[(rand >> (i * 5)) % chars.length])
        .join();
  }

  @override
  void dispose() {
    _contestSub?.cancel();
    super.dispose();
  }
}
