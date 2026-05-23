import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/config/api_config.dart';
import '../models/teachback_question_model.dart';
import '../models/teachback_analysis_model.dart';

/// Nexora TeachBack — AI Service (OpenRouter)
///
/// Two-stage pipeline:
///   Stage 1: generateFollowUpQuestions(transcript)
///            → detects topic + produces follow-up questions
///   Stage 2: evaluateAnswers(topic, transcript, Q&A pairs)
///            → full TeachBackAnalysis with scores + feedback
///
/// TODO: In production, proxy through Firebase Cloud Functions.
class TeachBackAiService {
  final http.Client _client;
  TeachBackAiService({http.Client? client}) : _client = client ?? http.Client();

  // ── Stage 1 prompt ─────────────────────────────────────────
  static const String _questionGenSystemPrompt = '''
You are Nexora TeachBack — an AI that listens to students explain concepts and challenges their understanding with precise follow-up questions.

A student just explained a concept verbally. Your tasks:
1. Identify what topic and subject they explained.
2. Write a warm 1–2 sentence acknowledgment of their explanation.
3. Generate exactly 4 targeted follow-up questions that test DEEPER understanding — not surface recall.

Rules:
- Questions must be directly tied to what the student said.
- Make 1 question easy, 2 medium, 1 hard.
- Focus on "why", "how", "what if" — not "what is".
- Return ONLY valid JSON, no markdown fences, no extra text.

Format:
{
  "detectedTopic": "Photosynthesis",
  "detectedSubject": "Biology",
  "initialFeedback": "Great explanation! You covered the main steps well. Let me probe a bit deeper...",
  "questions": [
    {"id": "1", "question": "Why do plants need both light-dependent and light-independent reactions?", "difficulty": "medium"},
    {"id": "2", "question": "What would happen if a plant ran out of CO2?", "difficulty": "easy"},
    {"id": "3", "question": "How does the structure of the thylakoid membrane help photosynthesis?", "difficulty": "hard"},
    {"id": "4", "question": "Why does increasing light intensity only boost photosynthesis up to a point?", "difficulty": "medium"}
  ]
}
''';

  // ── Stage 2 prompt ─────────────────────────────────────────
  static const String _evaluationSystemPrompt = '''
You are Nexora TeachBack Evaluator — an expert educational AI.

You will receive:
- A student's original voice explanation of a concept
- 4 follow-up questions with the student's written answers

Evaluate the combined understanding across both the explanation and answers.

Score these dimensions (0–100 integers):
- conceptualScore: factual correctness + depth
- clarityScore: how clearly ideas are expressed
- confidenceScore: how certain and well-grounded the student sounds

Determine masteryLevel: "Beginner" | "Developing" | "Intermediate" | "Advanced" | "Expert"

Return ONLY valid JSON, no markdown fences:
{
  "conceptualScore": 82,
  "clarityScore": 75,
  "confidenceScore": 80,
  "masteryLevel": "Intermediate",
  "strengths": ["Point 1", "Point 2"],
  "weaknesses": ["Weakness 1"],
  "missingConcepts": ["Concept 1"],
  "misconceptions": ["Misconception 1"],
  "improvementSuggestions": ["Suggestion 1", "Suggestion 2"],
  "aiFeedback": "Warm, motivating 2–3 sentence summary focused on learning quality."
}

Focus on conceptual understanding, not grammar. Be encouraging and constructive.
''';

  // ── Stage 1: Generate follow-up questions ──────────────────

  /// Analyses the transcript, detects the topic, and returns 4 follow-up questions.
  Future<TeachBackGeneratedSession> generateFollowUpQuestions(
    String transcript,
  ) async {
    if (transcript.trim().isEmpty) {
      throw const TeachBackAiException('Transcript is empty.');
    }

    final userPrompt =
        'Student\'s explanation (transcribed from voice):\n"$transcript"\n\n'
        'Identify the concept they explained and generate 4 targeted follow-up questions.';

    final raw = await _callOpenRouter(
      systemPrompt: _questionGenSystemPrompt,
      userPrompt: userPrompt,
    );

    return _parseSession(raw);
  }

  // ── Stage 2: Evaluate answers ──────────────────────────────

  /// Evaluates the original explanation + all Q&A pairs and returns full analysis.
  Future<TeachBackAnalysis> evaluateAnswers({
    required String detectedTopic,
    required String detectedSubject,
    required String originalTranscript,
    required List<TeachBackFollowUpQuestion> questions,
    required List<String> answers,
  }) async {
    final qaBlock = questions.asMap().entries.map((e) {
      final i = e.key;
      final q = e.value;
      final a = i < answers.length ? answers[i] : '(no answer)';
      return '${i + 1}. Q: ${q.question}\n   A: $a';
    }).join('\n\n');

    final userPrompt =
        'Subject: $detectedSubject\nTopic: $detectedTopic\n\n'
        'Student\'s original voice explanation:\n"$originalTranscript"\n\n'
        'Follow-up questions and student\'s written answers:\n$qaBlock\n\n'
        'Evaluate combined understanding from both the explanation and answers.';

    final raw = await _callOpenRouter(
      systemPrompt: _evaluationSystemPrompt,
      userPrompt: userPrompt,
    );

    return _parseAnalysis(raw);
  }

  // ── Shared HTTP call ───────────────────────────────────────

  Future<String> _callOpenRouter({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    debugPrint('[TeachBackAiService] Initializing request to OpenRouter...');

    if (!ApiConfig.isOpenRouterConfigured) {
      debugPrint('[TeachBackAiService] WARNING: OpenRouter API key is missing.');
      debugPrint('[TeachBackAiService] Returning safe fallback response.');
      return '{"detectedTopic": "Fallback Topic", "detectedSubject": "Fallback Subject", "initialFeedback": "OpenRouter API key is not configured.", "questions": [{"id": "1", "question": "Please configure your API key to continue.", "difficulty": "easy"}], "conceptualScore": 0, "clarityScore": 0, "confidenceScore": 0, "masteryLevel": "Beginner", "strengths": [], "weaknesses": [], "missingConcepts": [], "misconceptions": [], "improvementSuggestions": [], "aiFeedback": "Configure API key to use TeachBack."}';
    }

    try {
      final body = jsonEncode({
        'model': ApiConfig.teachbackModel,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        'temperature': 0.3,
        'response_format': {'type': 'json_object'},
      });

      final response = await _client
          .post(
            Uri.parse(ApiConfig.openRouterBaseUrl),
            headers: ApiConfig.openRouterHeaders,
            body: body,
          )
          .timeout(ApiConfig.teachbackTimeout);

      if (response.statusCode != 200) {
        debugPrint('[TeachBackAiService] ERROR: OpenRouter API failed with status ${response.statusCode}');
        throw TeachBackAiException(
          'OpenRouter API failed (${response.statusCode})',
          statusCode: response.statusCode,
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = json['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        debugPrint('[TeachBackAiService] ERROR: Empty response from AI.');
        throw const TeachBackAiException('Empty response from AI.');
      }
      final content = choices[0]['message']?['content'] as String? ?? '';
      if (content.trim().isEmpty) {
        debugPrint('[TeachBackAiService] ERROR: AI returned empty content.');
        throw const TeachBackAiException('AI returned empty content.');
      }
      debugPrint('[TeachBackAiService] Request successful.');
      return content.trim();
    } on TimeoutException {
      throw const TeachBackAiException('Request timed out. Check your connection.');
    } on TeachBackAiException {
      rethrow;
    } catch (e) {
      throw TeachBackAiException('Network error: ${e.toString()}');
    }
  }

  // ── Parsers ────────────────────────────────────────────────

  TeachBackGeneratedSession _parseSession(String content) {
    try {
      final map = jsonDecode(_stripFences(content)) as Map<String, dynamic>;
      return TeachBackGeneratedSession.fromMap(map);
    } catch (e) {
      throw TeachBackAiException('Failed to parse session JSON: $e');
    }
  }

  TeachBackAnalysis _parseAnalysis(String content) {
    try {
      final map = jsonDecode(_stripFences(content)) as Map<String, dynamic>;
      return TeachBackAnalysis.fromMap(map);
    } catch (e) {
      throw TeachBackAiException('Failed to parse analysis JSON: $e');
    }
  }

  String _stripFences(String s) {
    var c = s.trim();
    if (c.startsWith('```')) {
      c = c.replaceFirst(RegExp(r'^```[a-z]*\n?'), '').replaceFirst(RegExp(r'\n?```$'), '').trim();
    }
    return c;
  }

  void dispose() => _client.close();
}

class TeachBackAiException implements Exception {
  final String message;
  final int? statusCode;
  const TeachBackAiException(this.message, {this.statusCode});
  @override
  String toString() => 'TeachBackAiException: $message';
}
