import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/teachback_question_model.dart';
import '../models/teachback_analysis_model.dart';
import '../services/voice_recording_service.dart';
import '../services/sarvam_service.dart';
import '../services/teachback_ai_service.dart';

// ── Phase enum ─────────────────────────────────────────────────────────────
enum TeachBackPhase {
  idle,               // waiting for user to tap mic
  recording,          // voice being recorded
  transcribing,       // Sarvam STT in progress
  generatingQuestions,// AI generating follow-up questions
  answering,          // user answering follow-up questions
  evaluating,         // AI evaluating answers
  complete,           // results shown
}

/// Nexora TeachBack — Provider (free-form flow)
///
/// New flow:
///   idle → recording → transcribing → generatingQuestions
///       → answering → evaluating → complete
///
///  UI  →  TeachBackProvider
///                ↓ VoiceRecordingService (record package)
///                ↓ SarvamService (STT)
///                ↓ TeachBackAiService (question gen + evaluation)
///                ↓ Firestore (session persistence)
class TeachBackProvider extends ChangeNotifier {
  final VoiceRecordingService _recorder;
  final SarvamService _sarvam;
  final TeachBackAiService _ai;
  final FirebaseFirestore _firestore;

  TeachBackProvider({
    VoiceRecordingService? recorder,
    SarvamService? sarvam,
    TeachBackAiService? ai,
    FirebaseFirestore? firestore,
  })  : _recorder = recorder ?? VoiceRecordingService(),
        _sarvam = sarvam ?? SarvamService(),
        _ai = ai ?? TeachBackAiService(),
        _firestore = firestore ?? FirebaseFirestore.instance;

  // ── State ──────────────────────────────────────────────────
  TeachBackPhase _phase = TeachBackPhase.idle;
  TeachBackPhase get phase => _phase;

  bool get isRecording => _phase == TeachBackPhase.recording;
  bool get isPaused => _recorder.isPaused;

  int _recordingSeconds = 0;
  int get recordingSeconds => _recordingSeconds;
  String get formattedDuration => _recorder.formattedDuration;

  String _transcript = '';
  String get transcript => _transcript;

  TeachBackGeneratedSession? _session;
  TeachBackGeneratedSession? get generatedSession => _session;

  TeachBackAnalysis? _analysis;
  TeachBackAnalysis? get analysis => _analysis;

  String? _error;
  String? get error => _error;

  bool _permPermanentlyDenied = false;
  bool get isPermPermanentlyDenied => _permPermanentlyDenied;

  // ── Convenience getters ────────────────────────────────────
  bool get isLoading =>
      _phase == TeachBackPhase.transcribing ||
      _phase == TeachBackPhase.generatingQuestions ||
      _phase == TeachBackPhase.evaluating;

  String get loadingMessage => switch (_phase) {
        TeachBackPhase.transcribing => 'Converting your speech to text…',
        TeachBackPhase.generatingQuestions =>
          'Nexora is analysing your explanation…',
        TeachBackPhase.evaluating => 'Evaluating your understanding…',
        _ => 'Processing…',
      };

  // ── Recording ──────────────────────────────────────────────

  Future<void> startRecording() async {
    _clearError();
    try {
      await _recorder.startRecording(
        onTick: (s) {
          _recordingSeconds = s;
          notifyListeners();
        },
      );
      _phase = TeachBackPhase.recording;
      notifyListeners();
    } on VoiceRecordingException catch (e) {
      _permPermanentlyDenied = e.isPermanentlyDenied;
      _setError(e.message);
    } catch (e) {
      _setError('Could not start recording: $e');
    }
  }

  Future<void> pauseRecording() async {
    await _recorder.pauseRecording();
    notifyListeners();
  }

  Future<void> resumeRecording() async {
    await _recorder.resumeRecording(
      onTick: (s) {
        _recordingSeconds = s;
        notifyListeners();
      },
    );
    notifyListeners();
  }

  Future<void> cancelRecording() async {
    await _recorder.cancelRecording();
    _phase = TeachBackPhase.idle;
    _recordingSeconds = 0;
    notifyListeners();
  }

  /// Stop recording → STT → generate follow-up questions.
  Future<void> stopAndGenerateQuestions() async {
    _clearError();

    // 1. Stop recorder
    String? path;
    try {
      path = await _recorder.stopRecording();
    } on VoiceRecordingException catch (e) {
      _setError(e.message);
      return;
    }

    if (path == null || _recordingSeconds < 2) {
      _setError('Recording too short. Please speak for at least 2 seconds.');
      _phase = TeachBackPhase.idle;
      notifyListeners();
      return;
    }

    // 2. Sarvam STT
    _phase = TeachBackPhase.transcribing;
    notifyListeners();

    try {
      _transcript = await _sarvam.transcribeAudio(path);
    } on SarvamServiceException catch (e) {
      _phase = TeachBackPhase.idle;
      _setError('Speech-to-text failed: ${e.message}');
      return;
    }

    if (_transcript.trim().isEmpty) {
      _phase = TeachBackPhase.idle;
      _setError('Could not understand speech. Try speaking more clearly.');
      return;
    }

    // 3. AI — generate follow-up questions
    _phase = TeachBackPhase.generatingQuestions;
    notifyListeners();

    try {
      _session = await _ai.generateFollowUpQuestions(_transcript);
      _phase = TeachBackPhase.answering;
    } on TeachBackAiException catch (e) {
      _phase = TeachBackPhase.idle;
      _setError('AI failed to generate questions: ${e.message}');
      return;
    } finally {
      notifyListeners();
    }
  }

  // ── Submit answers → evaluate ──────────────────────────────

  /// Called by UI when user submits all answers.
  /// [answers] is ordered to match [generatedSession.questions].
  Future<void> submitAnswers(String uid, List<String> answers) async {
    if (_session == null) return;
    _clearError();
    _phase = TeachBackPhase.evaluating;
    notifyListeners();

    try {
      _analysis = await _ai.evaluateAnswers(
        detectedTopic: _session!.detectedTopic,
        detectedSubject: _session!.detectedSubject,
        originalTranscript: _transcript,
        questions: _session!.questions,
        answers: answers,
      );
      _phase = TeachBackPhase.complete;
    } on TeachBackAiException catch (e) {
      _phase = TeachBackPhase.answering;
      _setError('Evaluation failed: ${e.message}');
      return;
    } finally {
      notifyListeners();
    }

    // Persist to Firestore (non-fatal)
    _saveSession(uid, answers);
  }

  // ── Firestore ──────────────────────────────────────────────

  Future<void> _saveSession(String uid, List<String> answers) async {
    if (_session == null || _analysis == null) return;
    try {
      final qaList = _session!.questions.asMap().entries.map((e) => {
            'question': e.value.toMap(),
            'answer': e.key < answers.length ? answers[e.key] : '',
          }).toList();

      await _firestore
          .collection('teachback')
          .doc(uid)
          .collection('sessions')
          .add({
        'uid': uid,
        'detectedTopic': _session!.detectedTopic,
        'detectedSubject': _session!.detectedSubject,
        'transcript': _transcript,
        'questionsAndAnswers': qaList,
        'analysis': _analysis!.toMap(),
        'scores': {
          'conceptual': _analysis!.conceptualScore,
          'clarity': _analysis!.clarityScore,
          'confidence': _analysis!.confidenceScore,
          'overall': _analysis!.overallScore.round(),
        },
        'masteryLevel': _analysis!.masteryLevel,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[TeachBack] Firestore save failed: $e');
    }
  }

  Stream<QuerySnapshot> getSessionsStream(String uid) => _firestore
      .collection('teachback')
      .doc(uid)
      .collection('sessions')
      .orderBy('timestamp', descending: true)
      .limit(20)
      .snapshots();

  // ── Permission helpers ─────────────────────────────────────
  Future<void> openSettings() => openAppSettings();

  // ── Reset ──────────────────────────────────────────────────
  void reset() {
    _phase = TeachBackPhase.idle;
    _transcript = '';
    _session = null;
    _analysis = null;
    _recordingSeconds = 0;
    _permPermanentlyDenied = false;
    _error = null;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg;
    notifyListeners();
  }

  @override
  void dispose() {
    _recorder.dispose();
    _ai.dispose();
    super.dispose();
  }
}
