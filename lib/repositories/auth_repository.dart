import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../shared/models/user_model.dart';

class AuthRepository {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthRepository(this._authService, this._firestoreService);

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  User? get currentUser => _authService.currentUser;

  Future<UserModel> signInWithEmail(String email, String password) async {
    final userCredential = await _authService.signInWithEmail(email, password);
    final userDoc = await _firestoreService.getDocument('users', userCredential.user!.uid);
    if (!userDoc.exists) {
      return await _createUserDocument(userCredential.user!);
    }
    return UserModel.fromMap(userDoc.data() as Map<String, dynamic>, userDoc.id);
  }

  Future<UserModel> signUpWithEmail(String email, String password, String name) async {
    final userCredential = await _authService.signUpWithEmail(email, password, name);
    return await _createUserDocument(userCredential.user!, name: name);
  }

  Future<UserModel?> signInWithGoogle() async {
    final userCredential = await _authService.signInWithGoogle();
    if (userCredential == null || userCredential.user == null) return null;
    
    final userDoc = await _firestoreService.getDocument('users', userCredential.user!.uid);
    if (!userDoc.exists) {
      return await _createUserDocument(userCredential.user!, name: userCredential.user!.displayName);
    }
    return UserModel.fromMap(userDoc.data() as Map<String, dynamic>, userDoc.id);
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  Future<UserModel> _createUserDocument(User user, {String? name}) async {
    final userModel = UserModel(
      uid: user.uid,
      name: name ?? user.displayName ?? 'User',
      email: user.email ?? '',
      avatarUrl: user.photoURL,
      createdAt: DateTime.now(),
      xp: 0,
      streakDays: 0,
    );
    await _firestoreService.setDocument('users', user.uid, userModel.toMap());
    return userModel;
  }
}
