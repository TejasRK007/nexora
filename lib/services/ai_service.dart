import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/api_config.dart';

/// Nexora — AI Service
/// Handles communication with the OpenRouter API.
///
/// TODO: In production, proxy these calls through Firebase Cloud Functions
/// so the API key is never shipped in the client.
class AiService {
  final http.Client _client;

  AiService({http.Client? client}) : _client = client ?? http.Client();

  /// Sends a list of conversation messages to OpenRouter and returns the
  /// assistant's reply as a plain string.
  ///
  /// [messages] should follow the OpenAI chat format:
  /// ```json
  /// [
  ///   {"role": "system",    "content": "..."},
  ///   {"role": "user",      "content": "..."},
  ///   {"role": "assistant", "content": "..."},
  ///   ...
  /// ]
  /// ```
  ///
  /// Throws [AiServiceException] on any failure.
  Future<String> sendMessage(List<Map<String, String>> messages,
      {String? model}) async {
    debugPrint('[AiService] Initializing request to OpenRouter...');

    if (!ApiConfig.isOpenRouterConfigured) {
      debugPrint('[AiService] WARNING: OpenRouter API key is missing.');
      debugPrint('[AiService] Returning safe fallback response.');
      return 'I am currently running in offline mode. Please configure the OpenRouter API key to chat with me!';
    }

    try {
      final body = jsonEncode({
        'model': model ?? ApiConfig.defaultModel,
        'messages': messages,
      });

      final response = await _client
          .post(
            Uri.parse(ApiConfig.openRouterBaseUrl),
            headers: ApiConfig.openRouterHeaders,
            body: body,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        debugPrint('[AiService] ERROR: API request failed with status ${response.statusCode}');
        throw AiServiceException(
          'API request failed with status ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;

      // Parse the response
      final choices = json['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        debugPrint('[AiService] ERROR: Empty response from AI model');
        throw const AiServiceException('Empty response from AI model');
      }

      final content =
          choices[0]['message']?['content'] as String? ?? '';
      if (content.trim().isEmpty) {
        debugPrint('[AiService] ERROR: AI returned an empty message');
        throw const AiServiceException('AI returned an empty message');
      }

      debugPrint('[AiService] Request successful.');
      return content.trim();
    } on TimeoutException {
      debugPrint('[AiService] ERROR: Request timed out.');
      throw const AiServiceException(
        'Request timed out. Please check your connection and try again.',
      );
    } on FormatException {
      debugPrint('[AiService] ERROR: Invalid response format.');
      throw const AiServiceException('Invalid response format from API');
    } on AiServiceException {
      rethrow;
    } catch (e) {
      debugPrint('[AiService] ERROR: Network error: $e');
      throw AiServiceException('Network error: ${e.toString()}');
    }
  }

  /// Clean up underlying HTTP client.
  void dispose() {
    _client.close();
  }
}

/// Custom exception for AI service errors.
class AiServiceException implements Exception {
  final String message;
  final int? statusCode;

  const AiServiceException(this.message, {this.statusCode});

  @override
  String toString() => 'AiServiceException: $message';
}
