import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../repositories/auth_repository.dart';
import '../shared/models/user_model.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final FirestoreService _firestoreService;
  
  User? _firebaseUser;
  UserModel? _currentUserData;
  bool _isLoading = false;
  bool _isInitialized = false;

  AuthProvider(this._authRepository, this._firestoreService) {
    _authRepository.authStateChanges.listen(_onAuthStateChanged);
  }

  User? get firebaseUser => _firebaseUser;
  UserModel? get currentUserData => _currentUserData;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _firebaseUser != null;
  bool get isInitialized => _isInitialized;

  Future<void> _onAuthStateChanged(User? user) async {
    _firebaseUser = user;
    if (user == null) {
      _currentUserData = null;
    } else if (_currentUserData == null) {
      // App restarted — fetch user profile from Firestore
      try {
        final doc = await _firestoreService.getDocument('users', user.uid);
        if (doc.exists) {
          _currentUserData = UserModel.fromMap(
            doc.data() as Map<String, dynamic>,
            doc.id,
          );
        }
      } catch (_) {
        // Firestore fetch failed — user will see defaults
      }
    }
    _isInitialized = true;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> signInWithEmail(String email, String password) async {
    _setLoading(true);
    try {
      _currentUserData = await _authRepository.signInWithEmail(email, password);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signUpWithEmail(String email, String password, String name) async {
    _setLoading(true);
    try {
      _currentUserData = await _authRepository.signUpWithEmail(email, password, name);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      _currentUserData = await _authRepository.signInWithGoogle();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authRepository.signOut();
      _currentUserData = null;
    } finally {
      _setLoading(false);
    }
  }

  /// Reload `users/{uid}` into [currentUserData] after profile fields change elsewhere.
  Future<void> refreshCurrentUser() async {
    final user = _firebaseUser;
    if (user == null) return;
    try {
      final doc = await _firestoreService.getDocument('users', user.uid);
      if (doc.exists) {
        _currentUserData = UserModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
        notifyListeners();
      }
    } catch (_) {}
  }
}

