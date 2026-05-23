import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/contest_firestore_service.dart';

/// Global leaderboard + loading state (Firestore `leaderboards` collection).
class LeaderboardProvider extends ChangeNotifier {
  final ContestFirestoreService _service;

  LeaderboardProvider(this._service);

  List<Map<String, dynamic>> _rows = [];
  bool _loading = false;
  String? _error;
  StreamSubscription<List<Map<String, dynamic>>>? _sub;

  List<Map<String, dynamic>> get rows => _rows;
  bool get isLoading => _loading;
  String? get error => _error;

  void listenGlobal() {
    _sub?.cancel();
    _loading = true;
    _error = null;
    notifyListeners();
    _sub = _service.streamGlobalLeaderboard().listen(
      (list) {
        _rows = list;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Leaderboard unavailable: $e';
        _loading = false;
        notifyListeners();
      },
    );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
