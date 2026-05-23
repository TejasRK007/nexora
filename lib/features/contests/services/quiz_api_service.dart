import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/contest_question_model.dart';
import '../../../core/config/api_config.dart';

/// QuizAPI service — fetches questions for contests.
///
/// TODO (Production): Move API calls to Firebase Functions to protect the key.
/// Base URL: https://quizapi.io/api/v1/questions
class QuizApiService {
  // ── API Config ─────────────────────────────────────────
  static const String _baseUrl = ApiConfig.quizApiBaseUrl;
  static final String _apiKey = ApiConfig.quizApiKey;

  static const Duration _timeout = Duration(seconds: 15);
  static const int _maxRetries = 3;

  // ── Category presets for contest types ─────────────────
  static const Map<String, String> categoryMap = {
    'Linux': 'Linux',
    'Bash': 'Bash',
    'Docker': 'Docker',
    'SQL': 'SQL',
    'Kubernetes': 'Kubernetes',
    'HTML': 'HTML',
    'CSS': 'CSS',
    'JavaScript': 'JavaScript',
    'PHP': 'PHP',
    'WordPress': 'WordPress',
    'Laravel': 'Laravel',
    'Python': 'Python',
    'Code': 'Code',
    'DevOps': 'DevOps',
    'Network': 'Network',
    'CMS': 'CMS',
    'General': '',
  };

  // ── Public API ──────────────────────────────────────────

  /// Fetch [limit] questions for a given [category] and [difficulty].
  /// Retries up to [_maxRetries] times on network failure.
  Future<List<ContestQuestion>> fetchQuestions({
    String category = '',
    String difficulty = '',
    int limit = 10,
    List<String>? tags,
  }) async {
    if (!ApiConfig.isQuizApiConfigured) {
      throw StateError(
        'QuizAPI key is not configured. Use flutter run --dart-define=QUIZAPI_KEY=your_key '
        'or set a non-placeholder value via your build pipeline. '
        'TODO: Move QuizAPI calls to Firebase Functions in production.',
      );
    }
    for (int attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        final uri = _buildUri(
          category: category,
          difficulty: difficulty,
          limit: limit,
          tags: tags,
        );
        debugPrint('[QuizApiService] GET $uri (attempt $attempt)');

        final response = await http
            .get(uri, headers: {'X-Api-Key': _apiKey})
            .timeout(_timeout);

        if (response.statusCode == 200) {
          return _parseQuestions(response.body);
        } else if (response.statusCode == 429) {
          // Rate limited — wait and retry
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        } else {
          debugPrint('[QuizApiService] HTTP ${response.statusCode}');
          throw Exception('QuizAPI returned ${response.statusCode}');
        }
      } on http.ClientException catch (e) {
        if (attempt == _maxRetries) rethrow;
        debugPrint('[QuizApiService] Network error (attempt $attempt): $e');
        await Future.delayed(Duration(seconds: attempt));
      } catch (e) {
        if (attempt == _maxRetries) rethrow;
        debugPrint('[QuizApiService] Error (attempt $attempt): $e');
        await Future.delayed(Duration(seconds: attempt));
      }
    }
    throw Exception('Failed to fetch questions after $_maxRetries attempts');
  }

  // ── Private helpers ─────────────────────────────────────

  Uri _buildUri({
    required String category,
    required String difficulty,
    required int limit,
    List<String>? tags,
  }) {
    final params = <String, String>{'limit': limit.clamp(1, 20).toString()};
    final cat = category == 'Mixed' ? '' : category;
    if (cat.isNotEmpty) params['category'] = cat;
    if (difficulty.isNotEmpty) params['difficulty'] = difficulty;
    if (tags != null && tags.isNotEmpty) params['tags'] = tags.join(',');
    return Uri.parse(_baseUrl).replace(queryParameters: params);
  }

  List<ContestQuestion> _parseQuestions(String body) {
    try {
      final raw = json.decode(body);
      if (raw is! List) {
        debugPrint('[QuizApiService] Unexpected response type: ${raw.runtimeType}');
        return [];
      }
      final questions = raw
          .whereType<Map<String, dynamic>>()
          .map((j) {
            try {
              return ContestQuestion.fromJson(j);
            } catch (e) {
              debugPrint('[QuizApiService] Failed to parse question: $e');
              return null;
            }
          })
          .whereType<ContestQuestion>()
          .where((q) => q.question.isNotEmpty && q.answers.isNotEmpty)
          .toList();
      debugPrint('[QuizApiService] Parsed ${questions.length} valid questions');
      return questions;
    } catch (e) {
      debugPrint('[QuizApiService] Parse error: $e');
      return [];
    }
  }
}
