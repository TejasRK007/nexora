import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/mastery_tier.dart';
import '../services/adaptive_learning_firestore_service.dart';

/// Live mastery snapshot for the active topic (Firestore `topic_mastery`).
class MasteryProvider extends ChangeNotifier {
  MasteryProvider(this._fs);

  final AdaptiveLearningFirestoreService _fs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  String? _uid;
  String? _topicId;

  double masteryScore = 0;
  MasteryTier tier = MasteryTier.beginner;
  List<String> weakConcepts = [];
  List<String> difficultyHistory = [];

  void watchTopic({required String uid, required String topicId}) {
    if (_uid == uid && _topicId == topicId && _sub != null) return;
    _uid = uid;
    _topicId = topicId;
    _sub?.cancel();
    _sub = _fs.streamTopicMastery(uid, topicId).listen((doc) {
      _apply(doc);
      notifyListeners();
    });
  }

  Future<void> loadOnce({required String uid, required String topicId}) async {
    final doc = await _fs.getTopicMastery(uid, topicId);
    _apply(doc);
    notifyListeners();
  }

  void _apply(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists || doc.data() == null) {
      masteryScore = 0;
      tier = MasteryTier.beginner;
      weakConcepts = [];
      difficultyHistory = [];
      return;
    }
    final m = doc.data()!;
    masteryScore = (m['masteryScore'] as num?)?.toDouble() ?? 0;
    tier = MasteryTier.fromScore(masteryScore);
    final wc = m['weakConcepts'];
    if (wc is List) {
      weakConcepts = wc.map((e) => e.toString()).toList();
    } else {
      weakConcepts = [];
    }
    final dh = m['difficultyHistory'];
    if (dh is List) {
      difficultyHistory = dh.map((e) => e.toString()).toList();
    } else {
      difficultyHistory = [];
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
