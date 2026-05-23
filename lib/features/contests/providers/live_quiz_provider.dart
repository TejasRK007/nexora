import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/contest_gamification.dart';
import '../models/contest_model.dart';
import '../models/contest_question_model.dart';
import '../services/contest_firestore_service.dart';
import '../services/contest_scoring.dart';
import '../services/quiz_api_service.dart';

/// Manages the full live quiz lifecycle for a single contest.
///
/// Firestore holds the shared clock (`countdownEndsAt`, `questionEndsAt`,
/// `syncedQuestionIndex`) so every device stays aligned.
///
/// TODO: Move phase transitions to Cloud Functions for tamper-proof contests.
class LiveQuizProvider extends ChangeNotifier {
  final QuizApiService _quizApi;
  final ContestFirestoreService _firestoreService;

  LiveQuizProvider(this._quizApi, this._firestoreService);

  ContestModel? _contest;
  List<ContestQuestion> _questions = [];
  List<ContestParticipant> _participants = [];
  ContestParticipant? _myParticipant;
  String? _uid;

  bool _isLoading = false;
  bool _isFinished = false;
  bool _rewardsPersisted = false;
  String? _error;
  String? _selectedAnswer;
  bool _answered = false;
  bool _showExplanation = false;
  int _questionStartMs = 0;
  int? _fastestCorrectMs;
  int? _awardedXp;

  List<ContestChatMessage> _chatMessages = [];

  StreamSubscription<ContestModel?>? _contestSub;
  StreamSubscription? _participantSub;
  StreamSubscription? _chatSub;
  Timer? _syncTicker;
  bool _syncTickBusy = false;

  int _submittedForIndex = -1;
  int _timeoutFiredForIndex = -999;
  bool _completionScheduled = false;

  ContestModel? get contest => _contest;
  List<ContestQuestion> get questions => _questions;
  List<ContestParticipant> get participants => _participants;
  ContestParticipant? get myParticipant => _myParticipant;

  /// Safe cursor into the cached question list.
  int get currentIndex {
    final s = _contest?.syncedQuestionIndex;
    if (s == null || s < 0) return 0;
    if (_questions.isEmpty) return 0;
    return s.clamp(0, _questions.length - 1);
  }

  int get questionSecondsLeft {
    final end = _contest?.questionEndsAt;
    if (end == null) return 0;
    return end.difference(DateTime.now()).inSeconds.clamp(0, 9999);
  }

  int get countdownSeconds {
    final end = _contest?.countdownEndsAt;
    if (end == null) return 0;
    return end.difference(DateTime.now()).inSeconds.clamp(0, 999);
  }

  bool get isCountingDown =>
      _contest != null &&
      (_contest!.isGlobalCountdown ||
          (_contest!.status == ContestStatus.countdown &&
              _contest!.countdownEndsAt != null));

  bool get isLoading => _isLoading;
  bool get isFinished => _isFinished;
  String? get error => _error;
  String? get selectedAnswer => _selectedAnswer;
  bool get answered => _answered;
  bool get showExplanation => _showExplanation;
  List<ContestChatMessage> get chatMessages => _chatMessages;
  bool get hasQuestions => _questions.isNotEmpty;
  int get totalQuestions => _questions.length;

  double get progress {
    if (totalQuestions == 0) return 0;
    if (isCountingDown) return 0;
    final s = _contest?.syncedQuestionIndex;
    if (s == null || s < 0) return 0;
    return ((s.clamp(0, totalQuestions - 1) + 1) / totalQuestions)
        .clamp(0.0, 1.0);
  }

  int get awardedXp => _awardedXp ?? _myParticipant?.xpEarned ?? 0;

  ContestQuestion? get currentQuestion {
    if (_questions.isEmpty) return null;
    if (isCountingDown) return null;
    if (_contest?.status != ContestStatus.live) return null;
    final s = _contest!.syncedQuestionIndex;
    if (s == null || s < 0) return null;
    if (s >= _questions.length) return null;
    return _questions[s];
  }

  Future<void> initialize({
    required ContestModel contest,
    required String uid,
    required String displayName,
  }) async {
    _disposeSessionStreams();
    _contest = contest;
    _uid = uid;
    _isLoading = true;
    _isFinished = false;
    _rewardsPersisted = false;
    _completionScheduled = false;
    _error = null;
    _awardedXp = null;
    _fastestCorrectMs = null;
    _timeoutFiredForIndex = -999;
    notifyListeners();

    try {
      final participant = ContestParticipant.initial(uid, displayName);
      final outcome = await _firestoreService.joinContestTransaction(
        contest.id,
        participant,
      );

      switch (outcome) {
        case JoinContestOutcome.roomFull:
          _error = 'This contest is full.';
          _isLoading = false;
          notifyListeners();
          return;
        case JoinContestOutcome.contestEnded:
          _error = 'This contest has ended.';
          _isLoading = false;
          notifyListeners();
          return;
        case JoinContestOutcome.notFound:
          _error = 'Contest not found.';
          _isLoading = false;
          notifyListeners();
          return;
        case JoinContestOutcome.joinedNew:
        case JoinContestOutcome.rejoined:
          break;
      }

      _questions = await _firestoreService.fetchCachedQuestions(contest.id);
      if (_questions.isEmpty) {
        _questions = await _quizApi.fetchQuestions(
          category: contest.category,
          difficulty: contest.difficulty,
          limit: contest.questionCount,
        );
        if (_questions.isNotEmpty) {
          await _firestoreService.storeQuestions(contest.id, _questions);
          await _firestoreService.setQuestionCount(
              contest.id, _questions.length);
        }
      }

      if (_questions.isEmpty) {
        _error =
            'No questions available. Check QuizAPI key, category, or network.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      await _firestoreService.bootstrapLiveSessionIfNeeded(
        contestId: contest.id,
        countdownSeconds: 5,
      );

      _contestSub?.cancel();
      _contestSub =
          _firestoreService.streamContest(contest.id).listen(_onContestSnapshot);

      _participantSub?.cancel();
      _participantSub =
          _firestoreService.streamParticipants(contest.id).listen((list) {
        _participants = list;
        ContestParticipant? found;
        for (final p in list) {
          if (p.uid == uid) {
            found = p;
            break;
          }
        }
        _myParticipant = found ?? participant;
        notifyListeners();
      });

      _chatSub?.cancel();
      _chatSub = _firestoreService.streamChat(contest.id).listen((msgs) {
        _chatMessages = msgs;
        notifyListeners();
      });

      _syncTicker?.cancel();
      _syncTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        unawaited(_runSyncTick());
      });

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load contest: $e';
      _isLoading = false;
      notifyListeners();
      debugPrint('[LiveQuizProvider] Init error: $e');
    }
  }

  Future<void> _runSyncTick() async {
    if (_syncTickBusy || _isFinished) return;
    final id = _contest?.id;
    if (id == null) return;
    _syncTickBusy = true;
    try {
      await _maybeAutoSubmitOnDeadline();
      try {
        await _firestoreService.tryAdvanceContestClock(id);
      } catch (e) {
        debugPrint('[LiveQuizProvider] tryAdvanceContestClock: $e');
      }
      notifyListeners();
    } finally {
      _syncTickBusy = false;
    }
  }

  void _onContestSnapshot(ContestModel? c) {
    if (c == null) return;
    final prevSq = _contest?.syncedQuestionIndex;
    _contest = c;

    final sq = c.syncedQuestionIndex;
    if (sq != null && sq >= 0 && sq != prevSq) {
      _answered = false;
      _selectedAnswer = null;
      _showExplanation = false;
      _submittedForIndex = -1;
      _timeoutFiredForIndex = -999;
      _questionStartMs = DateTime.now().millisecondsSinceEpoch;
    }

    if (c.isSessionComplete && !_completionScheduled) {
      _completionScheduled = true;
      scheduleMicrotask(() => unawaited(_completeContestSession()));
    }
    notifyListeners();
  }

  Future<void> _maybeAutoSubmitOnDeadline() async {
    if (_isFinished) return;
    if (_contest?.status != ContestStatus.live) return;
    if (_answered) return;
    final q = currentQuestion;
    if (q == null) return;
    if (questionSecondsLeft > 0) return;
    final idx = currentIndex;
    if (_timeoutFiredForIndex == idx) return;
    _timeoutFiredForIndex = idx;
    await _autoSubmit();
  }

  Future<void> _autoSubmit() async {
    if (_answered) return;
    await _finalizeQuestion(null);
  }

  Future<void> selectAnswer(String key, String uid) async {
    if (_answered) return;
    _selectedAnswer = key;
    await _finalizeQuestion(key);
  }

  Future<void> _finalizeQuestion(String? key) async {
    if (_answered) return;
    _answered = true;
    notifyListeners();

    await _submitAnswer(key);

    _showExplanation = true;
    notifyListeners();
  }

  Future<void> _submitAnswer(String? key) async {
    if (_contest == null || _uid == null) return;
    final q = currentQuestion;
    if (q == null) return;
    final idx = currentIndex;
    if (_submittedForIndex == idx) return;
    _submittedForIndex = idx;

    final isCorrect = key != null && q.isCorrect(key);
    final timeTakenMs =
        DateTime.now().millisecondsSinceEpoch - _questionStartMs;

    if (isCorrect) {
      if (_fastestCorrectMs == null || timeTakenMs < _fastestCorrectMs!) {
        _fastestCorrectMs = timeTakenMs;
      }
    }

    final p = _myParticipant;
    final priorCorrect = p?.correctAnswers ?? 0;
    final priorAnswered = p?.totalAnswered ?? 0;
    final streakBefore = p?.streak ?? 0;

    final points = ContestScoring.pointsForAnswer(
      isCorrect: isCorrect,
      timeTakenMs: timeTakenMs,
      secondsPerQuestion: _contest?.secondsPerQuestion ?? 30,
      question: q,
      streakBeforeThisAnswer: streakBefore,
      correctSoFar: priorCorrect,
      answeredSoFar: priorAnswered,
    );

    try {
      await _firestoreService.submitAnswer(
        contestId: _contest!.id,
        uid: _uid!,
        questionIndex: idx,
        selectedKey: key ?? 'skipped',
        isCorrect: isCorrect,
        timeTakenMs: timeTakenMs,
        pointsEarned: points,
      );
    } catch (e) {
      debugPrint('[LiveQuizProvider] submitAnswer error: $e');
    }
  }

  Future<void> _completeContestSession() async {
    if (_rewardsPersisted) return;
    _syncTicker?.cancel();

    if (_contest == null || _uid == null) {
      _isFinished = true;
      notifyListeners();
      return;
    }

    try {
      final sorted = List<ContestParticipant>.from(_participants)
        ..sort((a, b) => b.score.compareTo(a.score));
      ContestParticipant? me;
      try {
        me = sorted.firstWhere((p) => p.uid == _uid);
      } catch (_) {
        me = _myParticipant;
      }
      if (me == null) return;

      final idx = sorted.indexWhere((p) => p.uid == _uid);
      final rank = idx < 0 ? sorted.length + 1 : idx + 1;
      final xp = ContestScoring.xpAfterContest(
        finalScore: me.score,
        contestXpCap: _contest!.xpReward,
        correctAnswers: me.correctAnswers,
        totalAnswered: me.totalAnswered,
        bestRank: rank,
      );
      _awardedXp = xp;

      final acc = me.totalAnswered == 0
          ? 0.0
          : me.correctAnswers / me.totalAnswered;
      final badges = ContestGamification.badgesForStats(
        fastestAnswerMs: _fastestCorrectMs ?? 999999,
        secondsPerQuestion: _contest!.secondsPerQuestion,
        maxStreak: me.streak,
        accuracy: acc,
        rank: rank,
      );

      await _firestoreService.setParticipantXpEarned(_contest!.id, _uid!, xp);

      await _firestoreService.writeContestParticipantResult(
        contestId: _contest!.id,
        uid: _uid!,
        summary: {
          'uid': _uid,
          'displayName': me.displayName,
          'score': me.score,
          'rank': rank,
          'xpEarned': xp,
          'badges': badges,
          'accuracy': acc,
          'finishedAt': Timestamp.now(),
        },
      );

      await _firestoreService.updateLeaderboardXp(
        _uid!,
        me.displayName,
        xp,
      );
      _rewardsPersisted = true;
    } catch (e) {
      debugPrint('[LiveQuizProvider] completeContestSession error: $e');
    } finally {
      _isFinished = true;
      notifyListeners();
    }
  }

  Future<void> sendChatMessage({
    required String contestId,
    required String uid,
    required String displayName,
    required String text,
    String? emoji,
  }) async {
    final msg = ContestChatMessage(
      id: '',
      uid: uid,
      displayName: displayName,
      text: text,
      emoji: emoji,
      createdAt: DateTime.now(),
    );
    await _firestoreService.sendChatMessage(contestId, msg);
  }

  void _disposeSessionStreams() {
    _syncTicker?.cancel();
    _syncTicker = null;
    _contestSub?.cancel();
    _contestSub = null;
    _participantSub?.cancel();
    _participantSub = null;
    _chatSub?.cancel();
    _chatSub = null;
  }

  @override
  void dispose() {
    _disposeSessionStreams();
    super.dispose();
  }

  void reset() {
    _disposeSessionStreams();
    _contest = null;
    _questions = [];
    _participants = [];
    _myParticipant = null;
    _uid = null;
    _isLoading = false;
    _isFinished = false;
    _rewardsPersisted = false;
    _error = null;
    _selectedAnswer = null;
    _answered = false;
    _showExplanation = false;
    _fastestCorrectMs = null;
    _awardedXp = null;
    _submittedForIndex = -1;
    _timeoutFiredForIndex = -999;
    _completionScheduled = false;
    notifyListeners();
  }
}
