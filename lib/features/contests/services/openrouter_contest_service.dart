import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/api_config.dart';

/// Optional OpenRouter-powered contest enhancements.
///
/// TODO (Production): Move to Firebase Cloud Functions — never ship secrets in clients.
class OpenRouterContestService {
  static const Duration _timeout = Duration(seconds: 25);

  /// Placeholder: would send question + user answer profile for richer explanations.
  Future<String?> explainQuestion({
    required String question,
    required String correctSummary,
  }) async {
    if (!ApiConfig.isOpenRouterConfigured) {
      debugPrint(
          '[OpenRouterContestService] Skipping AI explanation — configure OpenRouter key.',
      );
      return null;
    }
    try {
      final body = json.encode({
        'model': ApiConfig.defaultModel,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a concise tutor. Explain why the correct answer is right in under 80 words.',
          },
          {
            'role': 'user',
            'content': 'Question: $question\nCorrect idea: $correctSummary',
          },
        ],
      });
      final res = await http
          .post(
            Uri.parse(ApiConfig.openRouterBaseUrl),
            headers: ApiConfig.openRouterHeaders,
            body: body,
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final map = json.decode(res.body) as Map<String, dynamic>?;
      final choices = map?['choices'] as List<dynamic>?;
      final msg = choices?.isNotEmpty == true
          ? (choices!.first as Map)['message'] as Map<String, dynamic>?
          : null;
      return msg?['content']?.toString();
    } catch (e) {
      debugPrint('[OpenRouterContestService] explainQuestion error: $e');
      return null;
    }
  }

  /// Placeholder hook for adaptive difficulty / recommendations.
  Future<void> prefetchAdaptiveProfile({required String uid}) async {
    debugPrint(
        '[OpenRouterContestService] Adaptive profile prefetch (stub) for $uid',
    );
  }
}
