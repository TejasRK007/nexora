import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/config/api_config.dart';
import '../models/ai_analysis_model.dart';
import '../models/student_analytics_model.dart';
import 'analytics_aggregation_service.dart';

/// Calls Google Gemini to produce structured learning insights.
///
/// TODO: Move Gemini requests to Firebase Cloud Functions in production.
class StudentAnalysisService {
  StudentAnalysisService({http.Client? httpClient})
      : _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  final http.Client _http;
  final bool _ownsClient;
  static const int _maxRetries = 3;

  static const String _systemPrompt = '''
You are Nexora AI Learning Analyst.

Analyze the student's complete educational performance.

Evaluate:
- quiz and contest performance (accuracy trends, not only scores)
- TeachBack conceptual clarity, explanation quality, confidence signals
- adaptive learning progress (Reviva concepts, streaks, study rhythm)
- tutor chat engagement (session count as a proxy for help-seeking / curiosity)
- global competitive XP from leaderboards (persistence & motivation)
- weak vs strong subject/topic patterns
- consistency and revision habits

Generate:
- overall performance analysis
- strong subjects
- weak subjects
- improvement areas
- personalized roadmap
- revision recommendations
- adaptive study suggestions
- confidence score
- consistency score
- mastery level

Focus on conceptual learning quality, not marks alone.

Return structured JSON only with exactly these keys:
{
  "overallLevel": "",
  "masteryLevel": "",
  "confidenceScore": 0,
  "consistencyScore": 0,
  "conceptualUnderstanding": 0,
  "strengths": [],
  "weaknesses": [],
  "weakTopics": [],
  "strongTopics": [],
  "improvementAreas": [],
  "studyRecommendations": [],
  "revisionSuggestions": [],
  "learningStyle": "",
  "roadmap": [],
  "aiSummary": ""
}
Scores must be integers 0-100. Arrays must contain short strings.
''';

  Future<AiLearningInsights?> analyzeStudent(
    StudentAnalyticsAggregate aggregate,
  ) async {
    // 1. Check pre-computed RAG insights from Firestore — only use if fresh (< 10 min old)
    try {
      final docSnap = await FirebaseFirestore.instance
          .collection('ai_analysis')
          .doc(aggregate.uid)
          .get();
      if (docSnap.exists && docSnap.data() != null) {
        final data = docSnap.data()!;
        final generatedAt = data['generatedAt'];
        DateTime? cachedTime;
        if (generatedAt is String) {
          cachedTime = DateTime.tryParse(generatedAt);
        } else if (generatedAt != null) {
          // Firestore Timestamp
          cachedTime = (generatedAt as dynamic).toDate() as DateTime?;
        }
        final isFresh = cachedTime != null &&
            DateTime.now().difference(cachedTime) <
                const Duration(minutes: 10);
        if (isFresh) {
          debugPrint('[StudentAnalysisService] Using fresh cached insights (< 10 min old).');
          return AiLearningInsights.fromJson(data);
        }
        debugPrint('[StudentAnalysisService] Cache stale — running fresh analysis.');
      }
    } catch (e) {
      debugPrint('[StudentAnalysisService] Check ai_analysis doc error: $e');
    }

    if (!ApiConfig.isGeminiConfigured) {
      debugPrint(
          '[StudentAnalysisService] GEMINI_API_KEY not set — returning null to trigger heuristic fallback.',
      );
      return null;
    }

    final key = ApiConfig.geminiApiKey;
    final uri = Uri.parse(ApiConfig.geminiGenerateContentUrl).replace(
      queryParameters: {'key': key},
    );

    final payload = AnalyticsAggregationService.encodeForGeminiPrompt(aggregate);
    final userPrompt =
        'Here is the structured student analytics payload (JSON). '
        'Analyze it and output ONLY the required JSON object, no markdown.\n\n$payload';

    final body = json.encode({
      'systemInstruction': {
        'parts': [
          {'text': _systemPrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': userPrompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.35,
        'responseMimeType': 'application/json',
      },
    });

    Object? lastError;
    for (var attempt = 1; attempt <= _maxRetries + 1; attempt++) {
      try {
        final res = await _http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: body,
            )
            .timeout(ApiConfig.geminiTimeout);

        if (res.statusCode == 429) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
        if (res.statusCode < 200 || res.statusCode >= 300) {
          debugPrint(
              '[StudentAnalysisService] Gemini error body: ${res.body.length > 500 ? res.body.substring(0, 500) : res.body}');
          throw Exception('Gemini HTTP ${res.statusCode}');
        }

        final text = _extractTextFromGeminiResponse(res.body);
        if (text == null || text.isEmpty) {
          throw const FormatException('Empty Gemini response text');
        }
        return AiLearningInsights.parseModelText(text);
      } catch (e, st) {
        lastError = e;
        debugPrint('[StudentAnalysisService] attempt $attempt failed: $e\n$st');
        if (attempt > _maxRetries) break;
        await Future.delayed(Duration(milliseconds: 400 * attempt));
      }
    }
    debugPrint('[StudentAnalysisService] giving up: $lastError');
    return null;
  }

  String? _extractTextFromGeminiResponse(String body) {
    try {
      final map = json.decode(body) as Map<String, dynamic>;
      final promptFeedback = map['promptFeedback'];
      if (promptFeedback != null) {
        debugPrint('[StudentAnalysisService] promptFeedback: $promptFeedback');
      }
      final candidates = map['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        debugPrint('[StudentAnalysisService] no candidates: $map');
        return null;
      }
      final first = candidates.first as Map<String, dynamic>;
      final reason = first['finishReason']?.toString();
      if (reason != null && reason != 'STOP') {
        debugPrint('[StudentAnalysisService] finishReason: $reason');
      }
      final content = first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) return null;
      final text = parts.first['text'] as String?;
      return text;
    } catch (e) {
      debugPrint('[StudentAnalysisService] parse response: $e');
      return null;
    }
  }

  void dispose() {
    if (_ownsClient) {
      _http.close();
    }
  }
}
