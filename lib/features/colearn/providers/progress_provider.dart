import 'dart:async';
import 'package:flutter/material.dart';
import '../models/learning_session_model.dart';
import '../models/review_model.dart';
import '../services/colearn_firestore_service.dart';

/// Tracks learning progress, sessions, and gamification.
class ProgressProvider extends ChangeNotifier {
  final ColearnFirestoreService _service;

  List<LearningSessionModel> _sessions = [];
  List<ReviewModel> _reviews = [];
  bool _isLoading = false;
  StreamSubscription? _sessionsSub;
  StreamSubscription? _reviewsSub;

  ProgressProvider(this._service);

  List<LearningSessionModel> get sessions => _sessions;
  List<LearningSessionModel> get upcomingSessions =>
      _sessions.where((s) => s.isUpcoming).toList();
  List<LearningSessionModel> get completedSessions =>
      _sessions.where((s) => s.completionStatus == SessionStatus.completed).toList();
  List<ReviewModel> get reviews => _reviews;
  bool get isLoading => _isLoading;

  int get totalLearningMinutes =>
      completedSessions.fold(0, (sum, s) => sum + s.durationMinutes);
  int get completedExchangeCount => completedSessions.length;
  double get averageRating {
    if (_reviews.isEmpty) return 0.0;
    return _reviews.fold(0.0, (sum, r) => sum + r.overallRating) / _reviews.length;
  }

  /// Listen to user sessions and reviews.
  void listenToProgress(String uid) {
    _sessionsSub?.cancel();
    _reviewsSub?.cancel();
    _sessionsSub = _service.streamUserSessions(uid).listen((s) {
      _sessions = s;
      notifyListeners();
    });
    _reviewsSub = _service.streamReviewsForUser(uid).listen((r) {
      _reviews = r;
      notifyListeners();
    });
  }

  /// Create a new learning session.
  Future<void> scheduleSession(LearningSessionModel session) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _service.createLearningSession(session);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mark a session as completed.
  Future<void> completeSession(String sessionId, {String? notes, String? feedback}) async {
    await _service.updateLearningSession(sessionId, {
      'completionStatus': SessionStatus.completed.name,
      'sessionNotes': notes,
      'feedback': feedback,
    });
  }

  /// Submit a review for a peer.
  Future<void> submitReview(ReviewModel review) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _service.submitReview(review);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sessionsSub?.cancel();
    _reviewsSub?.cancel();
    super.dispose();
  }
}
