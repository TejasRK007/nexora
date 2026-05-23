import 'package:flutter/material.dart';
import '../repositories/data_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/models/subject_model.dart';
import '../shared/models/question_model.dart';
import '../shared/models/content_model.dart';

class DataProvider extends ChangeNotifier {
  final DataRepository _dataRepository;

  DataProvider(this._dataRepository);

  Future<void> submitQuiz(String uid, String subjectId, int score, int total) async {
    await _dataRepository.saveQuizResult(uid, subjectId, score, total);
    int xpEarned = (score / total * 100).round();
    await _dataRepository.updateProgress(uid, xpEarned);
  }

  Future<void> submitTeachback(String uid, String title, String content) async {
    await _dataRepository.saveTeachbackText(uid, title, content);
    await _dataRepository.updateProgress(uid, 50);
  }

  Future<void> sendChatMessage(String sessionId, String role, String content) async {
    await _dataRepository.saveChatMessage(sessionId, {
      'role': role,
      'content': content,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Stream<DocumentSnapshot> getUserStream(String uid) {
    return _dataRepository.getUserStream(uid);
  }

  Stream<List<SubjectModel>> getSubjectsStream() {
    return _dataRepository.getSubjectsStream();
  }

  Future<List<QuestionModel>> getQuestionsForSubject(String subjectId) {
    return _dataRepository.getQuestionsForSubject(subjectId);
  }

  Stream<List<ContentModel>> getContentStream() {
    return _dataRepository.getContentStream();
  }

  Future<List<Map<String, dynamic>>> getChaptersForSubject(String subjectId) {
    return _dataRepository.getChaptersForSubject(subjectId);
  }

  Future<void> saveEducationLevel(String uid, String level) async {
    await _dataRepository.saveEducationLevel(uid, level);
  }

  Future<void> saveSelectedSubjects(String uid, List<String> subjects) async {
    await _dataRepository.saveSelectedSubjects(uid, subjects);
  }

  /// Add subject / subject-area names to the user's profile (merge, no wipe).
  Future<void> appendUserSubjects(String uid, List<String> labelsToAdd) async {
    await _dataRepository.appendUserSubjects(uid, labelsToAdd);
  }

  Stream<DocumentSnapshot> getUserHomeStream(String uid) {
    return _dataRepository.getUserHomeStream(uid);
  }

  // ── Reviva ───────────────────────────────────────────

  Future<void> addRevivaConcept(String uid, String title) {
    return _dataRepository.addRevivaConcept(uid, title);
  }

  Future<void> updateRevivaConcept(String uid, String conceptId, int currentStep, bool doneToday) {
    return _dataRepository.updateRevivaConcept(uid, conceptId, currentStep, doneToday);
  }

  Future<void> deleteRevivaConcept(String uid, String conceptId) {
    return _dataRepository.deleteRevivaConcept(uid, conceptId);
  }

  Stream<QuerySnapshot> getRevivaStream(String uid) {
    return _dataRepository.getRevivaStream(uid);
  }
}
