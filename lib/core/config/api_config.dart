// Nexora — Centralised API Configuration
//
// ┌──────────────────────────────────────────────────────────────┐
// │  KEY LOADING PRIORITY                                        │
// │                                                              │
// │  1. --dart-define  (compile-time, for CI/CD & explicit runs) │
// │  2. DevKeys        (dev_keys.dart, for IDE Run button)       │
// │                                                              │
// │  This means:                                                 │
// │  • flutter run --dart-define=OPENROUTER_API_KEY=sk-...       │
// │    → uses the dart-define value                              │
// │  • Pressing Run in VS Code / Android Studio                  │
// │    → falls back to dev_keys.dart automatically               │
// │                                                              │
// │  SETUP (one-time):                                           │
// │  1. Open lib/core/config/dev_keys.dart                       │
// │  2. Replace 'YOUR_..._KEY' placeholders with real keys       │
// │  3. Save → press Run → everything works                      │
// │                                                              │
// │  ALTERNATIVE (without dev_keys.dart):                        │
// │  flutter run \                                               │
// │    --dart-define=OPENROUTER_API_KEY=sk-... \                 │
// │    --dart-define=GROQ_API_KEY=gsk_... \                      │
// │    --dart-define=SARVAM_API_KEY=... \                        │
// │    --dart-define=QUIZAPI_KEY=qa_... \                        │
// │    --dart-define=GEMINI_API_KEY=AI...                        │
// │                                                              │
// │  ANDROID STUDIO:                                             │
// │  Run → Edit Configurations → Additional Run Args →           │
// │    --dart-define=OPENROUTER_API_KEY=sk-...                   │
// │                                                              │
// │  TODO: In production, move API calls to a backend service    │
// │  (e.g. Firebase Cloud Functions) so the key is never shipped │
// │  inside the client binary.                                   │
// └──────────────────────────────────────────────────────────────┘
import 'package:flutter/foundation.dart';
import 'dev_keys.dart';

class ApiConfig {
  ApiConfig._();

  // ═══════════════════════════════════════════════════════════════
  // ── Key Resolution Helpers ────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════

  /// Returns the dart-define value if non-empty, otherwise the DevKeys fallback.
  /// A DevKeys value that starts with 'YOUR_' is treated as unconfigured.
  static String _resolve(String dartDefine, String devFallback) {
    if (dartDefine.isNotEmpty) return dartDefine;
    if (devFallback.isNotEmpty && !devFallback.startsWith('YOUR_')) {
      return devFallback;
    }
    return '';
  }

  // ═══════════════════════════════════════════════════════════════
  // ── Compile-time dart-define values (empty if not provided) ───
  // ═══════════════════════════════════════════════════════════════

  static const String _envOpenRouter = String.fromEnvironment('OPENROUTER_API_KEY');
  static const String _envGroq = String.fromEnvironment('GROQ_API_KEY');
  static const String _envSarvam = String.fromEnvironment('SARVAM_API_KEY');
  static const String _envQuizApi = String.fromEnvironment('QUIZAPI_KEY');
  static const String _envGemini = String.fromEnvironment('GEMINI_API_KEY');
  static const String _envAgora = String.fromEnvironment('AGORA_APP_ID');

  // ═══════════════════════════════════════════════════════════════
  // ── Resolved API Keys (dart-define → DevKeys fallback) ────────
  // ═══════════════════════════════════════════════════════════════

  static String get openRouterApiKey => _resolve(_envOpenRouter, DevKeys.openRouterApiKey);
  static String get groqApiKey => _resolve(_envGroq, DevKeys.groqApiKey);
  static String get sarvamApiKey => _resolve(_envSarvam, DevKeys.sarvamApiKey);
  static String get quizApiKey => _resolve(_envQuizApi, DevKeys.quizApiKey);
  static String get geminiApiKey => _resolve(_envGemini, DevKeys.geminiApiKey);
  static String get agoraAppId => _resolve(_envAgora, DevKeys.agoraAppId);

  // ═══════════════════════════════════════════════════════════════
  // ── Configuration Checks ──────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════

  static bool get isOpenRouterConfigured => openRouterApiKey.isNotEmpty;
  static bool get isGroqConfigured => groqApiKey.isNotEmpty;
  static bool get isSarvamConfigured => sarvamApiKey.isNotEmpty;
  static bool get isQuizApiConfigured => quizApiKey.isNotEmpty;
  static bool get isGeminiConfigured => geminiApiKey.isNotEmpty;
  static bool get isAgoraConfigured => agoraAppId.isNotEmpty;

  // ═══════════════════════════════════════════════════════════════
  // ── Debug: Print key status at startup (never prints full key) ─
  // ═══════════════════════════════════════════════════════════════

  /// Call once from main() to verify which keys are loaded.
  static void printKeyStatus() {
    if (!kDebugMode) return; // Only log in debug builds
    debugPrint('┌─────────────────────────────────────────┐');
    debugPrint('│  Nexora API Key Status                  │');
    debugPrint('├─────────────────────────────────────────┤');
    _logKey('OpenRouter', openRouterApiKey);
    _logKey('Groq STT', groqApiKey);
    _logKey('Sarvam', sarvamApiKey);
    _logKey('QuizAPI', quizApiKey);
    _logKey('Gemini', geminiApiKey);
    _logKey('Agora', agoraAppId);
    debugPrint('└─────────────────────────────────────────┘');
  }

  static void _logKey(String name, String key) {
    if (key.isEmpty) {
      debugPrint('│  ❌ $name: NOT CONFIGURED');
    } else {
      // Show first 8 chars only to confirm correctness without leaking
      final masked = '${key.substring(0, key.length < 8 ? key.length : 8)}...';
      debugPrint('│  ✅ $name: $masked');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ── OpenRouter ────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════

  static const String openRouterBaseUrl =
      'https://openrouter.ai/api/v1/chat/completions';

  /// Default model — easy to swap later.
  static const String defaultModel = 'google/gemini-2.0-flash-001';

  static Map<String, String> get openRouterHeaders => {
        'Authorization': 'Bearer $openRouterApiKey',
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://nexora.app',
        'X-Title': 'Nexora AI Tutor',
      };

  // ── System Prompt ────────────────────────────────────────
  static const String systemPrompt =
      'You are Nexora AI Tutor, an adaptive educational assistant. '
      'Explain concepts clearly, encourage learning, provide examples, '
      'adjust difficulty based on student understanding, and help students '
      'build deep conceptual clarity. '
      'Use markdown formatting when it helps — headings, bullet points, '
      'bold text, code blocks — to make your answers easy to read.';

  // ── Timeouts ─────────────────────────────────────────────
  static const Duration requestTimeout = Duration(seconds: 30);

  // ═══════════════════════════════════════════════════════════════
  // ── Groq Whisper (Speech-to-Text) ─────────────────────────────
  // ═══════════════════════════════════════════════════════════════

  static const String groqSttUrl =
      'https://api.groq.com/openai/v1/audio/transcriptions';

  /// whisper-large-v3-turbo: fastest + accurate.
  static const String groqWhisperModel = 'whisper-large-v3-turbo';

  static Map<String, String> get groqHeaders => {
        'Authorization': 'Bearer $groqApiKey',
      };

  // ═══════════════════════════════════════════════════════════════
  // ── TeachBack / OpenRouter ────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════

  /// Model used for TeachBack conceptual evaluation.
  static const String teachbackModel = 'google/gemini-2.0-flash-001';
  static const Duration teachbackTimeout = Duration(seconds: 45);

  // ═══════════════════════════════════════════════════════════════
  // ── QuizAPI ───────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════

  static const String quizApiBaseUrl = 'https://quizapi.io/api/v1/questions';

  // ═══════════════════════════════════════════════════════════════
  // ── Google Gemini (Learning Analytics) ────────────────────────
  // ═══════════════════════════════════════════════════════════════

  /// TODO: Move Gemini calls to Firebase Cloud Functions in production.
  static const String geminiGenerateContentUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  static const Duration geminiTimeout = Duration(seconds: 45);
}
