import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/ai_analysis_model.dart';
import '../models/student_analytics_model.dart';
import '../services/analytics_aggregation_service.dart';
import '../services/student_analysis_service.dart';

/// Coordinates Firestore aggregation, optional realtime user signals, and Gemini.
class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider(this._aggregation, this._analysis);

  final AnalyticsAggregationService _aggregation;
  final StudentAnalysisService _analysis;

  StudentAnalyticsAggregate? _aggregate;
  AiLearningInsights? _insights;
  bool _loadingAggregate = false;
  bool _loadingAi = false;
  String? _error;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _progressSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _leaderboardSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _quizResultsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _quizSessionsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _topicMasterySub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _teachbackSessionsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _aiAnalysisSub;
  Timer? _debounceRefresh;
  String? _listeningUid;
  DateTime? _lastAiRefresh;

  StudentAnalyticsAggregate? get aggregate => _aggregate;
  AiLearningInsights? get insights => _insights;
  bool get loadingAggregate => _loadingAggregate;
  bool get loadingAi => _loadingAi;
  String? get error => _error;

  /// Loads / refreshes aggregated Firestore metrics (bounded reads).
  Future<void> refreshAggregate(String uid) async {
    if (uid.isEmpty) return;
    _loadingAggregate = true;
    _error = null;
    notifyListeners();
    try {
      _aggregate = await _aggregation.buildAggregate(uid);
    } catch (e) {
      _error = 'Could not load learning data. ${e.toString()}';
      _aggregate = StudentAnalyticsAggregate.empty(uid);
      debugPrint('[AnalyticsProvider] refreshAggregate: $e');
    } finally {
      _loadingAggregate = false;
      notifyListeners();
    }
  }

  /// Calls Gemini with the latest aggregate (runs [refreshAggregate] if missing).
  Future<void> refreshAiInsights(String uid) async {
    if (uid.isEmpty) return;
    if (_aggregate == null || _aggregate!.uid != uid) {
      await refreshAggregate(uid);
    }
    _loadingAi = true;
    _error = null;
    notifyListeners();
    try {
      _insights = await _analysis.analyzeStudent(_aggregate!);
    } catch (e) {
      _error = 'AI analysis failed. ${e.toString()}';
      _insights = null;
      debugPrint('[AnalyticsProvider] refreshAiInsights: $e');
    } finally {
      _loadingAi = false;
      notifyListeners();
    }
  }

  /// Full dashboard refresh: aggregate + Gemini.
  Future<void> refreshAll(String uid) async {
    await refreshAggregate(uid);
    await refreshAiInsights(uid);
  }

  /// Live XP / streak from `users/{uid}` and XP mirror from `progress/{uid}`.
  /// Also listens to quiz / adaptive collections to [refreshAggregate] in the background.
  void listenUserDoc(String uid) {
    if (uid.isEmpty) return;
    if (_listeningUid == uid &&
        _userSub != null &&
        _quizSessionsSub != null &&
        _teachbackSessionsSub != null) {
      return;
    }
    _listeningUid = uid;
    _userSub?.cancel();
    _progressSub?.cancel();
    _leaderboardSub?.cancel();
    _quizResultsSub?.cancel();
    _quizSessionsSub?.cancel();
    _topicMasterySub?.cancel();
    _teachbackSessionsSub?.cancel();
    _aiAnalysisSub?.cancel();
    _debounceRefresh?.cancel();

    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snap) {
      final d = snap.data();
      if (d == null || _aggregate == null) return;
      final xp = (d['xp'] as num?)?.toInt();
      final streak = (d['streakDays'] as num?)?.toInt() ??
          (d['streak'] as num?)?.toInt();
      final mergedXp = xp != null
          ? (xp > _aggregate!.totalXp ? xp : _aggregate!.totalXp)
          : _aggregate!.totalXp;
      _aggregate = _aggregate!.copyWith(
        totalXp: mergedXp,
        streakDays: streak ?? _aggregate!.streakDays,
        aggregatedAt: DateTime.now(),
      );
      notifyListeners();
    });
    _progressSub = FirebaseFirestore.instance
        .collection('progress')
        .doc(uid)
        .snapshots()
        .listen((snap) {
      final d = snap.data();
      if (d == null || _aggregate == null) return;
      final xp = (d['xp'] as num?)?.toInt();
      if (xp == null) return;
      final mergedXp = xp > _aggregate!.totalXp ? xp : _aggregate!.totalXp;
      _aggregate = _aggregate!.copyWith(
        totalXp: mergedXp,
        aggregatedAt: DateTime.now(),
      );
      notifyListeners();
    });

    void scheduleRebuild() {
      _debounceRefresh?.cancel();
      _debounceRefresh = Timer(const Duration(milliseconds: 650), () {
        unawaited(_silentRebuildAndRefreshAi(uid));
      });
    }

    _leaderboardSub = FirebaseFirestore.instance
        .collection('leaderboards')
        .doc(uid)
        .snapshots()
        .listen((_) => scheduleRebuild());

    _quizResultsSub = FirebaseFirestore.instance
        .collection('quiz_results')
        .where('uid', isEqualTo: uid)
        .limit(1)
        .snapshots()
        .listen((_) => scheduleRebuild());

    _quizSessionsSub = FirebaseFirestore.instance
        .collection('quiz_sessions')
        .where('uid', isEqualTo: uid)
        .limit(1)
        .snapshots()
        .listen((_) => scheduleRebuild());

    _topicMasterySub = FirebaseFirestore.instance
        .collection('topic_mastery')
        .where('uid', isEqualTo: uid)
        .limit(1)
        .snapshots()
        .listen((_) => scheduleRebuild());

    _teachbackSessionsSub = FirebaseFirestore.instance
        .collection('teachback')
        .doc(uid)
        .collection('sessions')
        .limit(1)
        .snapshots()
        .listen((_) => scheduleRebuild());

    _aiAnalysisSub = FirebaseFirestore.instance
        .collection('ai_analysis')
        .doc(uid)
        .snapshots()
        .listen((snap) {
      if (snap.exists && snap.data() != null) {
        _insights = AiLearningInsights.fromJson(snap.data()!);
        notifyListeners();
      }
    });
  }

  Future<void> _silentRebuildAggregate(String uid) async {
    if (uid.isEmpty) return;
    try {
      final next = await _aggregation.buildAggregate(uid);
      _aggregate = next;
      _error = null;
    } catch (e) {
      debugPrint('[AnalyticsProvider] silent rebuild: $e');
    }
    notifyListeners();
  }

  /// Rebuilds aggregate then refreshes AI insights if 5+ min have passed.
  Future<void> _silentRebuildAndRefreshAi(String uid) async {
    await _silentRebuildAggregate(uid);
    final now = DateTime.now();
    final lastRefresh = _lastAiRefresh;
    final shouldRefreshAi = lastRefresh == null ||
        now.difference(lastRefresh) > const Duration(minutes: 5);
    if (shouldRefreshAi) {
      _lastAiRefresh = now;
      await _silentRefreshAi(uid);
    }
  }

  /// Silently calls Gemini / RAG and writes insights to Firestore.
  Future<void> _silentRefreshAi(String uid) async {
    if (uid.isEmpty || _aggregate == null) return;
    try {
      final fresh = await _analysis.analyzeStudent(_aggregate!);
      if (fresh != null) {
        // Write back to Firestore so real-time listeners on all devices update
        await FirebaseFirestore.instance
            .collection('ai_analysis')
            .doc(uid)
            .set({
          ...fresh.toJson(),
          'generatedAt': DateTime.now().toIso8601String(),
          'source': 'flutter_in_app',
        }, SetOptions(merge: false));
        _insights = fresh;
        notifyListeners();
        debugPrint('[AnalyticsProvider] AI insights refreshed & written to Firestore');
      }
    } catch (e) {
      debugPrint('[AnalyticsProvider] silent AI refresh: $e');
    }
  }

  void stopUserListener() {
    _userSub?.cancel();
    _userSub = null;
    _progressSub?.cancel();
    _progressSub = null;
    _leaderboardSub?.cancel();
    _leaderboardSub = null;
    _quizResultsSub?.cancel();
    _quizResultsSub = null;
    _quizSessionsSub?.cancel();
    _quizSessionsSub = null;
    _topicMasterySub?.cancel();
    _topicMasterySub = null;
    _teachbackSessionsSub?.cancel();
    _teachbackSessionsSub = null;
    _aiAnalysisSub?.cancel();
    _aiAnalysisSub = null;
    _debounceRefresh?.cancel();
    _debounceRefresh = null;
    _listeningUid = null;
  }

  @override
  void dispose() {
    stopUserListener();
    _analysis.dispose();
    super.dispose();
  }
}
