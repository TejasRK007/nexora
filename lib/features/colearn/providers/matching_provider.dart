import 'dart:async';
import 'package:flutter/material.dart';
import '../models/skill_profile_model.dart';
import '../models/match_model.dart';
import '../services/colearn_firestore_service.dart';
import '../services/matching_service.dart';

/// Manages peer matching state and discovery.
class MatchingProvider extends ChangeNotifier {
  final ColearnFirestoreService _firestoreService;
  final MatchingService _matchingService;

  List<MatchSuggestion> _suggestions = [];
  List<MatchModel> _activeMatches = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String? _filterSkill;
  StreamSubscription? _matchesSub;

  MatchingProvider(this._firestoreService, this._matchingService);

  List<MatchSuggestion> get suggestions {
    var result = _suggestions;
    if (_filterSkill != null && _filterSkill!.isNotEmpty) {
      result = _matchingService.filterBySkill(result, _filterSkill!);
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((s) =>
          s.peerName.toLowerCase().contains(q) ||
          s.theyTeachYou.any((sk) => sk.toLowerCase().contains(q)) ||
          s.youTeachThem.any((sk) => sk.toLowerCase().contains(q))).toList();
    }
    return result;
  }

  List<MatchModel> get activeMatches => _activeMatches;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterSkill(String? skill) {
    _filterSkill = skill;
    notifyListeners();
  }

  /// Compute match suggestions for the current user.
  Future<void> computeMatches(SkillProfileModel currentProfile) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Fetch all profiles once for matching
      final allProfiles = await _firestoreService.streamAllSkillProfiles().first;
      _suggestions = _matchingService.findMatches(currentProfile, allProfiles);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Listen to active matches for the current user.
  void listenToMatches(String uid) {
    _matchesSub?.cancel();
    _matchesSub = _firestoreService.streamUserMatches(uid).listen((matches) {
      _activeMatches = matches;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _matchesSub?.cancel();
    super.dispose();
  }
}
