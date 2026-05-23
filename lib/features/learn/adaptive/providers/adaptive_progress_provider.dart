import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../services/adaptive_learning_firestore_service.dart';

/// Aggregated streaks, XP from adaptive runs, and lightweight history for charts.
class AdaptiveProgressProvider extends ChangeNotifier {
  AdaptiveProgressProvider(this._fs);

  final AdaptiveLearningFirestoreService _fs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  String? _uid;

  int adaptiveStreak = 0;
  int adaptiveXp = 0;
  double lastSessionConfidence = 0;
  List<double> confidenceTrend = [];
  String learningPace = '—';

  void listen(String uid) {
    if (_uid == uid && _sub != null) return;
    _uid = uid;
    _sub?.cancel();
    _sub = _fs.streamAdaptiveProgress(uid).listen((doc) {
      _apply(doc);
      notifyListeners();
    });
  }

  Future<void> refresh(String uid) async {
    _uid = uid;
    final doc = await _fs.getAdaptiveProgress(uid);
    _apply(doc);
    notifyListeners();
  }

  void _apply(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists || doc.data() == null) {
      adaptiveStreak = 0;
      adaptiveXp = 0;
      lastSessionConfidence = 0;
      confidenceTrend = [];
      learningPace = '—';
      return;
    }
    final m = doc.data()!;
    adaptiveStreak = (m['adaptiveStreak'] as num?)?.toInt() ?? 0;
    adaptiveXp = (m['adaptiveXp'] as num?)?.toInt() ?? 0;
    lastSessionConfidence = (m['lastSessionConfidence'] as num?)?.toDouble() ?? 0;
    final raw = m['confidenceTrend'];
    if (raw is List) {
      confidenceTrend = raw.map((e) => (e as num).toDouble()).toList();
    } else {
      confidenceTrend = [];
    }
    learningPace = m['learningPace']?.toString() ?? '—';
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
