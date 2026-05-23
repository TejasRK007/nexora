import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../core/config/api_config.dart';

/// Nexora TeachBack — Groq Whisper Speech-to-Text Service
///
/// Transcribes recorded audio using Groq's Whisper API
/// (openai-compatible endpoint).
///
/// Endpoint : POST https://api.groq.com/openai/v1/audio/transcriptions
/// Model    : whisper-large-v3-turbo  (fast + accurate)
/// Formats  : m4a, mp3, mp4, wav, webm, ogg (≤ 25 MB)
///
/// TODO: In production, route through Firebase Cloud Functions
/// so the API key never ships inside the client binary.
class SarvamService {
  /// Transcribes [audioFilePath] using Groq Whisper.
  ///
  /// [languageCode] is optional BCP-47 (e.g. 'en', 'hi').
  /// Omitting it lets Whisper auto-detect the language.
  Future<String> transcribeAudio(
    String audioFilePath, {
    String? languageCode, // e.g. 'en' | 'hi' | null = auto-detect
  }) async {
    // 1. Validate file
    final file = File(audioFilePath);
    if (!await file.exists()) {
      throw SarvamServiceException('Audio file not found: $audioFilePath');
    }
    final fileSize = await file.length();
    if (fileSize == 0) {
      throw const SarvamServiceException('Audio file is empty — please record again.');
    }
    if (fileSize > 25 * 1024 * 1024) {
      throw const SarvamServiceException('Audio file exceeds 25 MB Groq limit.');
    }

    debugPrint('[SarvamService] Initializing STT request...');

    if (!ApiConfig.isSarvamConfigured) {
      debugPrint('[SarvamService] WARNING: Sarvam API key missing. Falling back to Groq STT.');
      if (!ApiConfig.isGroqConfigured) {
        debugPrint('[SarvamService] ERROR: Both Sarvam and Groq API keys are missing.');
        throw const SarvamServiceException(
          'Speech-to-text APIs are not configured. Please add the required API keys.',
        );
      }
    } else {
      debugPrint('[SarvamService] Using Sarvam API configuration.');
      // TODO: Implement actual Sarvam STT endpoint when available.
      // Falling back to Groq STT implementation for now since the endpoint is missing.
    }

    try {
      // 2. Build multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConfig.groqSttUrl),
      );

      request.headers.addAll(ApiConfig.groqHeaders);

      // Attach audio bytes
      final audioBytes = await file.readAsBytes();
      final filename = audioFilePath.split('/').last.split('\\').last;
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          audioBytes,
          filename: filename,
        ),
      );

      // Required Groq fields
      request.fields['model'] = ApiConfig.groqWhisperModel;
      request.fields['response_format'] = 'json';

      // Optional: set language (improves accuracy & speed when known)
      if (languageCode != null && languageCode.isNotEmpty) {
        // Groq expects ISO-639-1 codes (2-letter): 'en', 'hi', etc.
        // Strip region suffix if present (e.g. 'en-IN' → 'en')
        request.fields['language'] = languageCode.split('-').first;
      }

      // 3. Send with timeout
      final streamed = await request
          .send()
          .timeout(ApiConfig.teachbackTimeout);

      final response = await http.Response.fromStream(streamed);

      if (response.statusCode != 200) {
        final body = _safeBody(response.body);
        throw SarvamServiceException(
          'Groq Whisper API failed (${response.statusCode}): $body',
          statusCode: response.statusCode,
        );
      }

      // 4. Parse response — Groq returns { "text": "..." }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final text = json['text'] as String?;

      if (text == null || text.trim().isEmpty) {
        throw const SarvamServiceException('Groq returned an empty transcript.');
      }

      return text.trim();
    } on TimeoutException {
      throw const SarvamServiceException(
        'Groq Whisper request timed out. Check your connection.',
      );
    } on SarvamServiceException {
      rethrow;
    } catch (e) {
      throw SarvamServiceException('STT error: ${e.toString()}');
    }
  }

  String _safeBody(String body) {
    try {
      return jsonDecode(body).toString();
    } catch (_) {
      return body;
    }
  }
}

/// Exception type kept as-is so the provider import is unchanged.
class SarvamServiceException implements Exception {
  final String message;
  final int? statusCode;
  const SarvamServiceException(this.message, {this.statusCode});
  @override
  String toString() => 'SarvamServiceException: $message';
}
