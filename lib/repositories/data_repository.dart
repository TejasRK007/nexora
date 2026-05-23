import '../services/firestore_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/models/subject_model.dart';
import '../shared/models/question_model.dart';
import '../shared/models/content_model.dart';

class DataRepository {
  final FirestoreService _firestoreService;

  DataRepository(this._firestoreService);

  Future<void> saveQuizResult(String uid, String subjectId, int score, int total) async {
    await _firestoreService.addDocument('quiz_results', {
      'uid': uid,
      'subjectId': subjectId,
      'score': score,
      'total': total,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProgress(String uid, int addedXp) async {
    // Also update XP on user document
    await _firestoreService.setDocument('users', uid, {
      'xp': FieldValue.increment(addedXp),
    });
    
    await _firestoreService.setDocument('progress', uid, {
      'xp': FieldValue.increment(addedXp),
      'lastActivity': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveChatMessage(String sessionId, Map<String, dynamic> messageData) async {
    await _firestoreService.setDocument(
      'chat_sessions', 
      sessionId, 
      {'lastUpdated': FieldValue.serverTimestamp()},
    );
    await _firestoreService.addDocument('chat_sessions/$sessionId/messages', messageData);
  }

  Future<void> saveTeachbackText(String uid, String title, String content) async {
    await _firestoreService.addDocument('teachback', {
      'uid': uid,
      'title': title,
      'content': content,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<DocumentSnapshot> getUserStream(String uid) {
    return _firestoreService.documentStream('users', uid);
  }

  Stream<List<SubjectModel>> getSubjectsStream() {
    return _firestoreService.collectionStream('subjects').map(
      (snapshot) => snapshot.docs.map((doc) => SubjectModel.fromMap(doc.data() as Map<String, dynamic>)).toList()
    );
  }

  Future<List<QuestionModel>> getQuestionsForSubject(String subjectId) async {
    final snapshot = await _firestoreService.collectionStream('questions').first;
    return snapshot.docs.map((doc) => QuestionModel.fromMap(doc.data() as Map<String, dynamic>))
      .where((q) => q.subjectId == subjectId).toList();
  }

  Stream<List<ContentModel>> getContentStream() {
    return _firestoreService.collectionStream('content').map(
      (snapshot) => snapshot.docs.map((doc) => ContentModel.fromMap(doc.data() as Map<String, dynamic>)).toList()
    );
  }

  Future<List<Map<String, dynamic>>> getChaptersForSubject(String subjectId) async {
    final snapshot = await _firestoreService.collectionStream('chapters').first;
    return snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>)
      .where((c) => c['subjectId'] == subjectId).toList();
  }

  Future<void> saveEducationLevel(String uid, String level) async {
    await _firestoreService.setDocument('users', uid, {
      'educationLevel': level,
    });
  }

  Future<void> saveSelectedSubjects(String uid, List<String> subjects) async {
    await _firestoreService.setDocument('users', uid, {
      'selectedSubjects': subjects,
      'subjectMastery': { for (var s in subjects) s: 0.0 },
      'dailyGoal': { 'target': subjects.length, 'completed': 0 },
      'weeklyStudyHours': [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      'totalStudyMinutes': 0,
      'streakDays': 0,
    });
  }

  /// Merges [labelsToAdd] into [users.selectedSubjects] without removing existing entries.
  /// Ensures [subjectMastery] has keys for every merged subject string.
  Future<void> appendUserSubjects(String uid, List<String> labelsToAdd) async {
    final snap = await _firestoreService.getDocument('users', uid);
    if (!snap.exists) return;
    final data = snap.data() as Map<String, dynamic>;
    final existing = List<String>.from(data['selectedSubjects'] ?? []);
    final mastery = Map<String, dynamic>.from(data['subjectMastery'] ?? {});
    final goal = Map<String, dynamic>.from(data['dailyGoal'] is Map ? data['dailyGoal'] as Map : {});

    final merged = <String>{...existing};
    for (final raw in labelsToAdd) {
      final t = raw.trim();
      if (t.isEmpty) continue;
      merged.add(t);
    }
    final list = merged.toList();
    for (final s in list) {
      mastery.putIfAbsent(s, () => 0.0);
    }
    final prevCompleted = (goal['completed'] as num?)?.toInt() ?? 0;
    await _firestoreService.setDocument('users', uid, {
      'selectedSubjects': list,
      'subjectMastery': mastery,
      'dailyGoal': {
        'target': list.length,
        'completed': prevCompleted > list.length ? list.length : prevCompleted,
      },
    });
  }

  Stream<DocumentSnapshot> getUserHomeStream(String uid) {
    return _firestoreService.documentStream('users', uid);
  }

  // ── Reviva ───────────────────────────────────────────

  Future<void> addRevivaConcept(String uid, String title) async {
    await _firestoreService.addDocument('users/$uid/reviva', {
      'title': title,
      'currentStep': 0, // 0 to 5 (matches 1, 3, 7, 20, 30)
      'doneToday': false,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateRevivaConcept(String uid, String conceptId, int currentStep, bool doneToday) async {
    await _firestoreService.setDocument('users/$uid/reviva', conceptId, {
      'currentStep': currentStep,
      'doneToday': doneToday,
    });
  }

  Future<void> deleteRevivaConcept(String uid, String conceptId) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).collection('reviva').doc(conceptId).delete();
  }

  Stream<QuerySnapshot> getRevivaStream(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('reviva')
        .orderBy('addedAt', descending: true)
        .snapshots();
  }
}
