import 'dart:async';
import 'package:flutter/material.dart';
import '../models/skill_profile_model.dart';
import '../services/colearn_firestore_service.dart';

/// Manages the current user's skill profile state.
class SkillProvider extends ChangeNotifier {
  final ColearnFirestoreService _service;

  SkillProfileModel? _profile;
  bool _isLoading = false;
  StreamSubscription? _profileSub;

  SkillProvider(this._service);

  SkillProfileModel? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get hasProfile =>
      _profile != null &&
      _profile!.knownSkills.isNotEmpty &&
      _profile!.learningSkills.isNotEmpty;

  /// Start listening to the current user's skill profile.
  void listenToProfile(String uid) {
    _profileSub?.cancel();
    _profileSub = _service.streamSkillProfile(uid).listen((p) {
      _profile = p;
      notifyListeners();
    });
  }

  /// Save or update the skill profile.
  Future<void> saveProfile(SkillProfileModel profile) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _service.saveSkillProfile(profile);
      _profile = profile;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update online status.
  Future<void> setOnline(String uid, bool online) async {
    await _service.updateOnlineStatus(uid, online);
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }
}
