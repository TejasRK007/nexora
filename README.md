# 🚀 Nexora — AI-Powered Adaptive Learning Platform

> A Flutter application that combines AI tutoring, adaptive quizzes, peer skill exchange, gamified contests, and deep learning analytics into one intelligent study companion.

---

## 📑 Table of Contents

- [Overview](#-overview)
- [Features](#-features)
- [Architecture](#-architecture)
- [AI & LangChain-Style Pipeline](#-ai--langchain-style-pipeline)
  - [AI Tutor Chat](#1-ai-tutor-chat)
  - [TeachBack Engine](#2-teachback-engine)
  - [Adaptive Learning Engine](#3-adaptive-learning-engine)
  - [Student Analysis (Gemini)](#4-student-analysis-gemini)
  - [Smart Roadmap](#5-smart-roadmap)
- [Firebase Integration](#-firebase-integration)
- [Project Structure](#-project-structure)
- [API Keys & Configuration](#-api-keys--configuration)
- [Getting Started](#-getting-started)
- [Firestore Data Model](#-firestore-data-model)
- [Tech Stack](#-tech-stack)

---

## 🎯 Overview

**Nexora** is a full-stack Flutter mobile app that acts as an intelligent personal tutor. It doesn't just deliver content — it *understands* how you learn, adapts difficulty in real time, challenges you to teach back what you've learned, matches you with peer learners, and generates an AI-powered analysis of your strengths and weaknesses.

The core philosophy: **learn smarter, not harder**.

---

## ✨ Features

| Feature | Description |
|---|---|
| 🤖 **AI Tutor Chat** | Conversational AI powered by OpenRouter (Gemini 2.0 Flash). Full chat history, Firestore persistence, markdown rendering |
| 🎤 **TeachBack** | Record yourself explaining a concept → AI transcribes, generates follow-up questions, evaluates mastery |
| 🧠 **Adaptive Quiz** | Questions that dynamically change difficulty based on your speed and accuracy |
| 🗺️ **Smart Roadmap** | AI-guided learning paths for topics like Flutter, DSA, Python, Machine Learning, etc. |
| 👥 **CoLearn** | Live peer skill-exchange with video calls (Agora RTC), skill matching, in-session chat |
| 🏆 **Contests** | Live quiz competitions with leaderboards and XP rewards |
| 📊 **Analytics** | Gemini-powered comprehensive learning report: mastery levels, weak topics, revision plan |
| ⏱️ **Pomodoro Timer** | Focus mode with local notifications for structured study sessions |
| 🔔 **Notifications** | Local & Firebase Cloud Messaging push notifications |
| 📚 **Library** | Curated subject and chapter browser |

---

## 🏗️ Architecture

Nexora follows a clean layered architecture:

```
UI (Screens & Widgets)
        │
        ▼
Providers (ChangeNotifier — state management)
        │
        ▼
Services / Repositories (business logic + API calls)
        │
   ┌────┴────┐
   ▼         ▼
Firestore   External APIs
            (OpenRouter, Groq, Gemini, QuizAPI, Agora)
```

**Key patterns:**
- **Provider** (`provider` package) for reactive state
- **Repository pattern** — `AuthRepository`, `DataRepository` abstract Firestore calls
- **Service layer** — each feature has dedicated services (e.g. `AiService`, `TeachBackAiService`, `AdaptiveEngineService`)
- **Feature-first folder structure** — each screen, model, provider, service, and widget lives inside its feature directory

---

## 🤖 AI & LangChain-Style Pipeline

This is the heart of Nexora. While Nexora doesn't use the LangChain *library* directly, it implements the **same conceptual patterns** that LangChain is built on: **chains**, **prompts**, **structured output**, **memory (context windows)**, and **tool routing**.

Here's how each AI pipeline works:

---

### 1. AI Tutor Chat

**Files:**
- [`lib/services/ai_service.dart`](lib/services/ai_service.dart)
- [`lib/providers/ai_chat_provider.dart`](lib/providers/ai_chat_provider.dart)
- [`lib/core/config/api_config.dart`](lib/core/config/api_config.dart)

**Model:** `google/gemini-2.0-flash-001` via **OpenRouter**

**Pipeline:**

```
User types message
       │
       ▼
AiChatProvider.sendMessage()
       │
       ├─► Add user message to local list
       ├─► Save user message to Firestore (chat_sessions/{sessionId}/messages)
       │
       ▼
_buildConversationHistory()  ← ✨ This is the "Memory / Context Window" step
       │
       │  Builds: [ system_prompt, last_20_messages... ]
       │  Filters: skips welcome/error messages
       │
       ▼
AiService.sendMessage(conversationHistory)
       │
       ▼
POST https://openrouter.ai/api/v1/chat/completions
  body: { model, messages: [...] }
       │
       ▼
Parse response → choices[0].message.content
       │
       ▼
Add AI reply to local list + save to Firestore
       │
       ▼
notifyListeners() → UI rebuilds
```

**System Prompt (the "Prompt Template"):**
```
You are Nexora AI Tutor, an adaptive educational assistant.
Explain concepts clearly, encourage learning, provide examples,
adjust difficulty based on student understanding...
Use markdown formatting — headings, bullet points, bold text, code blocks.
```

**Context Management (LangChain's "Memory" equivalent):**
- Keeps the last **20 messages** in context
- Filters out system/welcome/error messages
- Always prepends the `system` prompt as the first message in the array

---

### 2. TeachBack Engine

**Files:**
- [`lib/features/teachback/services/teachback_ai_service.dart`](lib/features/teachback/services/teachback_ai_service.dart)
- [`lib/features/teachback/services/sarvam_service.dart`](lib/features/teachback/services/sarvam_service.dart)
- [`lib/features/teachback/services/voice_recording_service.dart`](lib/features/teachback/services/voice_recording_service.dart)

**Model:** `google/gemini-2.0-flash-001` via **OpenRouter** + `whisper-large-v3-turbo` via **Groq STT**

**This is a 4-step chain — the most LangChain-like pipeline in the app:**

```
Step 1 — RECORD
  User speaks into microphone
  VoiceRecordingService captures audio (record package)
       │
       ▼
Step 2 — TRANSCRIBE  (Speech-to-Text Chain)
  Groq Whisper API (whisper-large-v3-turbo)
  POST https://api.groq.com/openai/v1/audio/transcriptions
  → Returns: transcript string
       │
       ▼
Step 3 — QUESTION GENERATION  (LLM Chain #1)
  System prompt: "You are Nexora TeachBack — identify the topic,
                  generate 4 follow-up questions (1 easy, 2 medium, 1 hard)"
  User prompt: "Student's explanation: {transcript}"
  
  POST OpenRouter → response_format: { type: "json_object" }
  
  Structured JSON output:
  {
    "detectedTopic": "...",
    "detectedSubject": "...",
    "initialFeedback": "...",
    "questions": [
      { "id": "1", "question": "...", "difficulty": "medium" },
      ...
    ]
  }
       │
       ▼
  Student answers each follow-up question (written)
       │
       ▼
Step 4 — EVALUATION  (LLM Chain #2)
  System prompt: "You are Nexora TeachBack Evaluator —
                  score conceptual understanding, clarity, confidence (0-100)"
  User prompt: "Subject: {subject}\nTopic: {topic}\n
                Original explanation: {transcript}\n
                Q&A pairs: {questions + answers}"
  
  Structured JSON output:
  {
    "conceptualScore": 82,
    "clarityScore": 75,
    "confidenceScore": 80,
    "masteryLevel": "Intermediate",
    "strengths": [...],
    "weaknesses": [...],
    "missingConcepts": [...],
    "misconceptions": [...],
    "improvementSuggestions": [...],
    "aiFeedback": "..."
  }
```

**Why this is a "Chain":**
- Output of Step 2 (transcript) is input to Step 3
- Output of Step 3 (questions) is combined with Step 2 output as input to Step 4
- Each LLM call uses a different **system prompt** specialised for its task
- `response_format: json_object` enforces structured output (like LangChain's `JsonOutputParser`)

---

### 3. Adaptive Learning Engine

**Files:**
- [`lib/features/learn/adaptive/services/adaptive_engine_service.dart`](lib/features/learn/adaptive/services/adaptive_engine_service.dart)
- [`lib/features/learn/adaptive/services/adaptive_question_pool_service.dart`](lib/features/learn/adaptive/services/adaptive_question_pool_service.dart)
- [`lib/features/learn/adaptive/services/adaptive_learning_firestore_service.dart`](lib/features/learn/adaptive/services/adaptive_learning_firestore_service.dart)

**This is the "pure logic" engine — no LLM calls, but implements IRT-inspired adaptive logic:**

```
User answers a question
       │
       ▼
Record: { correct: bool, responseTimeMs: int }
       │
       ▼
AdaptiveEngineService.blendConfidenceSample()
  → speedConfidenceFactor(responseTimeMs)
    • < 12s  → high speed confidence (0.55–1.0)
    • > 45s  → low speed confidence (0.15)
  → confidence = correct ? 0.55 + 0.45*speed : 0.25*speed
       │
       ▼
AdaptiveEngineService.recommendNextDifficulty()
  Rules:
  • 2+ consecutive wrong → step DOWN (easy ← medium ← hard)
  • 3+ consecutive correct + ≥66% accuracy + fast → step UP
  • Last 5 questions: ≤35% accuracy → step DOWN
  • Last 5 questions: ≥85% accuracy + not slow → step UP
       │
       ▼
AdaptiveQuestionPoolService.fetchNextQuestion(difficulty)
  → Tries Firestore pool first
  → Falls back to QuizAPI (https://quizapi.io)
       │
       ▼
Session ends → AdaptiveEngineService.mergeMasteryScore()
  mastery = prior * 0.65 + sessionAccuracy * 0.3 + hardBonus * 0.05
       │
       ▼
Save to Firestore: adaptive_sessions, topic_mastery
```

**Mastery Tiers:**
| Score | Tier |
|---|---|
| < 40% | Beginner |
| 40–59% | Developing |
| 60–74% | Intermediate |
| 75–89% | Advanced |
| ≥ 90% | Expert |

---

### 4. Student Analysis (Gemini)

**Files:**
- [`lib/features/analytics/services/student_analysis_service.dart`](lib/features/analytics/services/student_analysis_service.dart)
- [`lib/features/analytics/services/analytics_aggregation_service.dart`](lib/features/analytics/services/analytics_aggregation_service.dart)

**Model:** `gemini-2.0-flash` via **Google Generative Language API** (direct REST)

**Pipeline (RAG-style with Firestore caching):**

```
AnalyticsProvider triggered (screen open)
       │
       ▼
AnalyticsAggregationService.aggregate(uid)
  Reads from Firestore:
  • quiz_sessions     → accuracy, scores
  • teachback_sessions → conceptual scores, mastery levels
  • adaptive_sessions  → topic progress, streaks
  • chat_sessions     → session count (proxy for curiosity)
  • leaderboard_entries → XP, contest rankings
  → Returns: StudentAnalyticsAggregate (structured data blob)
       │
       ▼
StudentAnalysisService.analyzeStudent(aggregate)
       │
       ├─► CHECK CACHE: ai_analysis/{uid} in Firestore
       │   If < 10 minutes old → return cached AiLearningInsights
       │
       ▼ (cache miss or stale)
  Encode aggregate as JSON prompt string
       │
       ▼
POST https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent
  systemInstruction: "You are Nexora AI Learning Analyst. Analyze..."
  contents: [{ role: "user", parts: [{ text: {json_payload} }] }]
  generationConfig: { temperature: 0.35, responseMimeType: "application/json" }
       │
  Retry logic: up to 3 attempts, exponential backoff
  Handles 429 rate-limit with increasing delays
       │
       ▼
Parse structured JSON response:
  {
    "overallLevel": "...",
    "masteryLevel": "...",
    "confidenceScore": 0-100,
    "consistencyScore": 0-100,
    "strengths": [...],
    "weaknesses": [...],
    "weakTopics": [...],
    "strongTopics": [...],
    "improvementAreas": [...],
    "studyRecommendations": [...],
    "revisionSuggestions": [...],
    "learningStyle": "...",
    "roadmap": [...],
    "aiSummary": "..."
  }
       │
       ▼
Save result to Firestore ai_analysis/{uid} (cache for next 10 min)
       │
       ▼
Display in Analytics Dashboard
```

**Why this is RAG-like:**
- It *retrieves* real student performance data from Firestore (the "retrieval" step)
- *Augments* the Gemini prompt with structured real data
- *Generates* a personalised analysis (not generic advice)
- Results are cached to avoid redundant API calls

---

### 5. Smart Roadmap

**Files:**
- [`lib/features/learn/roadmap/roadmap_service.dart`](lib/features/learn/roadmap/roadmap_service.dart)
- [`lib/features/learn/roadmap/roadmap_templates.dart`](lib/features/learn/roadmap/roadmap_templates.dart)
- [`lib/features/learn/roadmap/roadmap_provider.dart`](lib/features/learn/roadmap/roadmap_provider.dart)

**This is a hybrid template + Firestore + AI routing system:**

```
User navigates to roadmap (with topic args)
       │
       ▼
RoadmapService.resolveFromArguments(args)
  Extracts: topicId, topicTitle, subject, subjectName
  Looks up AdaptiveTopicCatalog for metadata
  Determines:
    progressKey → unique key for Firestore progress doc
    templateKey → which curated roadmap to show
       │
       ▼
Template Selection (keyword routing — like LangChain Router):
  1. AdaptiveTopicCatalog ID → templateKey mapping
  2. Keyword detection in topic title blob:
     "flutter" → flutter template
     "dsa / data structure" → dsa template
     "machine learning" → ai_ml template
     "python" → python template
     "math / algebra" → mathematics template
     etc.
  3. Fallback → generate nodes from seedConcepts
       │
       ▼
RoadmapService.loadNodes(resolution)
  1. Try curated local template (RoadmapTemplates)
  2. Try Firestore override: roadmaps/{templateKey}
  3. Fallback: generate nodes from seedConcepts
       │
       ▼
Node completion tracked in Firestore:
  roadmap_progress/{uid}__{progressKey}
    completedNodeIds: [...],
    masteryProgress: 0.0–1.0
  completed_nodes (append-only log)
```

---

## 🔥 Firebase Integration

| Service | Usage |
|---|---|
| **Firebase Auth** | Email/password + Google Sign-In |
| **Cloud Firestore** | Chat sessions, quiz sessions, roadmap progress, analytics, user profiles |
| **Firebase Storage** | Audio file uploads for TeachBack voice recordings |
| **Firebase Messaging** | Push notifications for CoLearn calls, contests |
| **Firebase Analytics** | User event tracking |
| **Firebase Crashlytics** | Crash reporting |

### Firestore Rules

> See [`docs/firestore/ROADMAP_RULES.md`](docs/firestore/ROADMAP_RULES.md) for the Smart Roadmap security rules snippet. Merge that snippet into your full `firestore.rules` — do **not** deploy it as a standalone file if you have other collections.

---

## 📁 Project Structure

```
lib/
├── main.dart                    # App entry point; wires all providers
├── app.dart                     # Root MaterialApp + routing
├── firebase_options.dart        # Auto-generated Firebase config
│
├── core/
│   ├── config/
│   │   ├── api_config.dart      # All API URLs, keys, system prompts
│   │   └── dev_keys.dart        # Local dev key overrides (git-ignored)
│   ├── theme/                   # App color scheme & typography
│   └── utils/                   # Shared helpers
│
├── services/                    # App-level services
│   ├── ai_service.dart          # OpenRouter HTTP client (core AI)
│   ├── auth_service.dart        # Firebase Auth wrapper
│   ├── firestore_service.dart   # Generic Firestore helpers
│   ├── notification_service.dart
│   ├── seed_service.dart        # Firestore seeding
│   └── storage_service.dart     # Firebase Storage
│
├── repositories/
│   ├── auth_repository.dart
│   └── data_repository.dart
│
├── providers/
│   ├── ai_chat_provider.dart    # AI Tutor state + Firestore persistence
│   ├── auth_provider.dart
│   └── data_provider.dart
│
├── features/
│   ├── auth/                    # Login, register, Google Sign-In
│   ├── home/                    # Home dashboard
│   ├── onboarding/              # First-run onboarding flow
│   ├── splash/                  # Splash screen
│   │
│   ├── tutor/
│   │   └── tutor_chat_screen.dart  # AI chat UI
│   │
│   ├── learn/
│   │   ├── learn_screen.dart
│   │   ├── adaptive_quiz_screen.dart
│   │   ├── teachback_screen.dart
│   │   │
│   │   ├── adaptive/            # Adaptive quiz engine
│   │   │   ├── services/
│   │   │   │   ├── adaptive_engine_service.dart   # Core IRT-inspired logic
│   │   │   │   ├── adaptive_question_pool_service.dart
│   │   │   │   └── adaptive_learning_firestore_service.dart
│   │   │   └── providers/
│   │   │       ├── adaptive_quiz_provider.dart
│   │   │       ├── adaptive_progress_provider.dart
│   │   │       └── mastery_provider.dart
│   │   │
│   │   ├── roadmap/             # Smart learning roadmaps
│   │   │   ├── roadmap_service.dart
│   │   │   ├── roadmap_templates.dart
│   │   │   ├── roadmap_provider.dart
│   │   │   └── smart_roadmap_screen.dart
│   │   │
│   │   └── pomodoro/            # Focus timer with notifications
│   │
│   ├── teachback/               # TeachBack voice+AI assessment
│   │   └── services/
│   │       ├── teachback_ai_service.dart  # 2-stage AI chain
│   │       ├── sarvam_service.dart        # Sarvam TTS/STT
│   │       └── voice_recording_service.dart
│   │
│   ├── colearn/                 # Peer skill exchange
│   │   └── services/
│   │       ├── agora_service.dart         # Agora RTC video calls
│   │       ├── matching_service.dart      # Skill-match algorithm
│   │       ├── colearn_firestore_service.dart
│   │       └── call_invitation_service.dart
│   │
│   ├── contests/                # Live quiz competitions
│   │   └── services/
│   │       ├── quiz_api_service.dart      # QuizAPI integration
│   │       └── contest_firestore_service.dart
│   │
│   ├── analytics/               # AI learning analytics
│   │   └── services/
│   │       ├── student_analysis_service.dart      # Gemini analysis + caching
│   │       └── analytics_aggregation_service.dart # Firestore data aggregation
│   │
│   ├── quiz/
│   ├── progress/
│   ├── library/
│   ├── subject/
│   ├── path/
│   ├── diagnostic/
│   ├── notifications/
│   └── settings/
│
└── shared/
    └── models/                  # Shared data models
        ├── chat_message_model.dart
        ├── question_model.dart
        └── ...
```

---

## 🔑 API Keys & Configuration

All API keys are managed via [`lib/core/config/api_config.dart`](lib/core/config/api_config.dart) with a two-level priority system:

```
Priority 1: --dart-define (CI/CD & explicit runs)
Priority 2: dev_keys.dart (IDE "Run" button — local only)
```

### Setup (One-Time)

1. Open [`lib/core/config/dev_keys.dart`](lib/core/config/dev_keys.dart)
2. Replace the `YOUR_..._KEY` placeholders with real keys:

```dart
class DevKeys {
  static const String openRouterApiKey = 'sk-or-v1-...';   // Required for AI Chat & TeachBack
  static const String groqApiKey       = 'gsk_...';         // Required for voice transcription
  static const String sarvamApiKey     = '...';             // Optional: Sarvam STT/TTS
  static const String quizApiKey       = 'qa_...';          // Required for Quiz questions
  static const String geminiApiKey     = 'AIza...';         // Required for Analytics
  static const String agoraAppId       = '...';             // Required for CoLearn video calls
}
```

3. Save → Press **Run** → All keys load automatically.

### CI/CD / Command-Line

```bash
flutter run \
  --dart-define=OPENROUTER_API_KEY=sk-or-v1-... \
  --dart-define=GROQ_API_KEY=gsk_... \
  --dart-define=SARVAM_API_KEY=... \
  --dart-define=QUIZAPI_KEY=qa_... \
  --dart-define=GEMINI_API_KEY=AIza... \
  --dart-define=AGORA_APP_ID=...
```

### Android Studio

`Run → Edit Configurations → Additional Run Args → --dart-define=OPENROUTER_API_KEY=sk-...`

### Key Status at Startup

At launch, `ApiConfig.printKeyStatus()` prints a masked status table to the debug console:

```
┌─────────────────────────────────────────┐
│  Nexora API Key Status                  │
├─────────────────────────────────────────┤
│  ✅ OpenRouter: sk-or-v1...
│  ✅ Groq STT:   gsk_1234...
│  ❌ Sarvam:     NOT CONFIGURED
│  ✅ QuizAPI:    qa_abc1...
│  ✅ Gemini:     AIzaSyA...
│  ✅ Agora:      abc123...
└─────────────────────────────────────────┘
```

> ⚠️ **Security:** Never commit `dev_keys.dart` with real keys. It is listed in `.gitignore`. In production, proxy all AI API calls through **Firebase Cloud Functions** so keys are never shipped inside the client binary.

---

## 🔍 RAG Pipeline Verification Commands

Use these commands to inspect, debug, and validate every stage of the Nexora AI/RAG pipeline without opening the app.

> **Prerequisites:**  
> - [Firebase CLI](https://firebase.google.com/docs/cli) installed (`npm install -g firebase-tools`)  
> - `curl` + `jq` available in your terminal  
> - Replace `<UID>` with a real Firestore user document ID throughout

---

### Stage 0 — Check API Key Status (App Boot)

The app prints a masked key table on every debug launch. Reproduce it locally:

```bash
# Run the app and grep the key status block from debug output
flutter run 2>&1 | grep -A 10 "Nexora API Key Status"
```

Expected output:
```
│  ✅ OpenRouter: sk-or-v1...
│  ✅ Groq STT:   gsk_1234...
│  ❌ Sarvam:     NOT CONFIGURED
│  ✅ QuizAPI:    qa_abc1...
│  ✅ Gemini:     AIzaSyA...
│  ✅ Agora:      abc123...
```

---

### Stage 1 — Retrieval: Firestore Data Sources

The `AnalyticsAggregationService` reads **8 Firestore collections** per user. Verify each one:

```bash
# 1. User profile (XP, streak, subjects)
firebase firestore:get "users/<UID>"

# 2. Progress document
firebase firestore:get "progress/<UID>"

# 3. Quiz results (last 50, scored by subject)
firebase firestore:query "quiz_results" --where "uid=<UID>" --limit 50

# 4. TeachBack sessions (last 20, ordered by timestamp)
firebase firestore:query "teachback/<UID>/sessions" \
  --order-by "timestamp,desc" --limit 20

# 5. Contest participation (collection group query)
firebase firestore:query --collection-group "participants" \
  --where "uid=<UID>" --limit 30

# 6. Reviva (spaced repetition) concept cards
firebase firestore:query "users/<UID>/reviva" --limit 40

# 7. AI Tutor chat sessions (proxy for curiosity/engagement)
firebase firestore:query "chat_sessions" --where "uid=<UID>" --limit 40

# 8. Leaderboard (XP + contests played)
firebase firestore:get "leaderboards/<UID>"
```

---

### Stage 2 — Retrieval (Adaptive Layer)

These collections feed the adaptive accuracy signals into the aggregate:

```bash
# Adaptive quiz sessions (quiz_sessions collection)
firebase firestore:query "quiz_sessions" --where "uid=<UID>" --limit 50

# Per-topic mastery scores
firebase firestore:query "topic_mastery" --where "uid=<UID>" --limit 40
```

Check that each doc has the expected accuracy fields:

```bash
# Verify a single quiz_session doc structure
firebase firestore:query "quiz_sessions" \
  --where "uid=<UID>" --limit 1 | \
  python3 -c "import sys,json; d=json.load(sys.stdin); print(json.dumps(d, indent=2))"
```

Expected fields per `quiz_sessions` doc:
```json
{
  "uid": "<UID>",
  "topicName": "Algebra",
  "accuracy": 0.72,
  "correct": 9,
  "answered": 12,
  "weakConcepts": ["Quadratic equations", "Inequalities"]
}
```

---

### Stage 3 — Augmentation: Verify the Prompt Payload

The `AnalyticsAggregationService.encodeForGeminiPrompt()` serialises the aggregate to JSON before sending to Gemini. To see exactly what Gemini receives, add this temporary debug print to `student_analysis_service.dart` and run the analytics screen:

```dart
// Temporary — add inside analyzeStudent() before the HTTP call
debugPrint('[RAG DEBUG] Gemini payload:\n$userPrompt');
```

Then capture the output:

```bash
flutter run 2>&1 | grep -A 200 "\[RAG DEBUG\] Gemini payload"
```

The payload should look like:

```json
{
  "uid": "<UID>",
  "totalXp": 1240,
  "streakDays": 7,
  "quizAttempts": 34,
  "avgQuizAccuracy": 0.681,
  "teachbackSessions": 5,
  "avgTeachbackConceptual": 74.2,
  "avgTeachbackClarity": 68.5,
  "avgTeachbackConfidence": 71.0,
  "contestSessions": 3,
  "adaptiveSessionCount": 12,
  "avgAdaptiveAccuracy": 0.623,
  "inferredWeakTopics": ["Trigonometry", "Organic Chemistry"],
  "inferredStrongTopics": ["Algebra", "Mechanics"],
  "tutorChatSessions": 8,
  "leaderboardTotalXp": 1800
}
```

---

### Stage 4 — Generation: Test the Gemini API Directly

Send the same payload to Gemini directly to isolate the model from the app:

```bash
# Set your key
export GEMINI_API_KEY="AIzaSy..."

# Test Gemini endpoint
curl -s -X POST \
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$GEMINI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "systemInstruction": {
      "parts": [{"text": "You are Nexora AI Learning Analyst. Return structured JSON only with keys: overallLevel, masteryLevel, confidenceScore, consistencyScore, strengths, weaknesses, weakTopics, strongTopics, improvementAreas, studyRecommendations, revisionSuggestions, learningStyle, roadmap, aiSummary"}]
    },
    "contents": [{
      "role": "user",
      "parts": [{"text": "Analyze this student: {\"uid\":\"test\",\"quizAttempts\":20,\"avgQuizAccuracy\":0.65,\"teachbackSessions\":3,\"inferredWeakTopics\":[\"Trigonometry\"],\"inferredStrongTopics\":[\"Algebra\"]}. Output ONLY the required JSON."}]
    }],
    "generationConfig": {
      "temperature": 0.35,
      "responseMimeType": "application/json"
    }
  }' | jq '.candidates[0].content.parts[0].text | fromjson'
```

Expected response structure:
```json
{
  "overallLevel": "Developing",
  "masteryLevel": "Intermediate",
  "confidenceScore": 62,
  "consistencyScore": 70,
  "strengths": ["Algebra fundamentals"],
  "weaknesses": ["Trigonometric identities"],
  "weakTopics": ["Trigonometry"],
  "strongTopics": ["Algebra"],
  "improvementAreas": ["Practice sin/cos/tan identities daily"],
  "studyRecommendations": ["Use Adaptive Challenge on Trigonometry"],
  "revisionSuggestions": ["Spaced repetition for formulas"],
  "learningStyle": "Visual-analytical",
  "roadmap": ["Master algebra → trig identities → calculus prep"],
  "aiSummary": "You have a solid algebra base. Focus on trig."
}
```

---

### Stage 5 — Cache Layer: Verify Firestore Cache

After the first successful Gemini call, the result is cached in Firestore for 10 minutes:

```bash
# Check if cache exists for a user
firebase firestore:get "ai_analysis/<UID>"
```

Expected fields:
```json
{
  "overallLevel": "Intermediate",
  "masteryLevel": "Developing",
  "confidenceScore": 68,
  "generatedAt": "2026-05-23T14:00:00.000Z",
  "aiSummary": "..."
}
```

**Force a cache refresh** (delete the doc so next app open re-runs Gemini):

```bash
firebase firestore:delete "ai_analysis/<UID>" --yes
```

**Check cache age** (should be < 10 minutes for a hit):

```bash
firebase firestore:get "ai_analysis/<UID>" | \
  python3 -c "
import sys, json
from datetime import datetime, timezone
data = json.load(sys.stdin)
gen = data.get('generatedAt', '')
if gen:
    t = datetime.fromisoformat(gen.replace('Z','+00:00'))
    age = (datetime.now(timezone.utc) - t).total_seconds() / 60
    print(f'Cache age: {age:.1f} minutes (fresh < 10 min)')
"
```

---

### Stage 6 — TeachBack AI Chain: Test OpenRouter Directly

Test Stage 1 (question generation) of the TeachBack pipeline:

```bash
export OPENROUTER_API_KEY="sk-or-v1-..."

curl -s -X POST "https://openrouter.ai/api/v1/chat/completions" \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  -H "Content-Type: application/json" \
  -H "HTTP-Referer: https://nexora.app" \
  -H "X-Title: Nexora AI Tutor" \
  -d '{
    "model": "google/gemini-2.0-flash-001",
    "messages": [
      {
        "role": "system",
        "content": "You are Nexora TeachBack. A student explained a concept. Identify the topic and generate exactly 4 follow-up questions (1 easy, 2 medium, 1 hard). Return ONLY valid JSON: {\"detectedTopic\":\"\",\"detectedSubject\":\"\",\"initialFeedback\":\"\",\"questions\":[{\"id\":\"1\",\"question\":\"\",\"difficulty\":\"\"}]}"
      },
      {
        "role": "user",
        "content": "Student explanation: Photosynthesis is when plants use sunlight and CO2 to make glucose and release oxygen."
      }
    ],
    "temperature": 0.3,
    "response_format": {"type": "json_object"}
  }' | jq '.choices[0].message.content | fromjson'
```

Test Stage 2 (evaluation):

```bash
curl -s -X POST "https://openrouter.ai/api/v1/chat/completions" \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  -H "Content-Type: application/json" \
  -H "HTTP-Referer: https://nexora.app" \
  -H "X-Title: Nexora AI Tutor" \
  -d '{
    "model": "google/gemini-2.0-flash-001",
    "messages": [
      {
        "role": "system",
        "content": "You are Nexora TeachBack Evaluator. Score conceptualScore, clarityScore, confidenceScore (0-100), masteryLevel (Beginner/Developing/Intermediate/Advanced/Expert), strengths, weaknesses, missingConcepts, misconceptions, improvementSuggestions, aiFeedback. Return ONLY valid JSON."
      },
      {
        "role": "user",
        "content": "Subject: Biology\nTopic: Photosynthesis\n\nOriginal explanation:\n\"Plants use sunlight, CO2 and water to make glucose and release oxygen.\"\n\nFollow-up Q&A:\n1. Q: Why do plants need both light-dependent and light-independent reactions?\n   A: Because one uses light to make ATP and NADPH, and the other uses those to fix CO2 into glucose."
      }
    ],
    "temperature": 0.3,
    "response_format": {"type": "json_object"}
  }' | jq '.choices[0].message.content | fromjson'
```

---

### Stage 7 — AI Tutor Chat: Test Context Window

Verify the chat context is correctly assembled (last 20 messages + system prompt):

```bash
# Count messages in a chat session
firebase firestore:query "chat_sessions/<SESSION_ID>/messages" | \
  python3 -c "import sys,json; d=json.load(sys.stdin); print(f'Message count: {len(d)}')"

# View messages ordered by timestamp
firebase firestore:query "chat_sessions/<SESSION_ID>/messages" \
  --order-by "timestamp,asc" --limit 25
```

Test the AI Tutor directly (simulating the `_buildConversationHistory()` output):

```bash
curl -s -X POST "https://openrouter.ai/api/v1/chat/completions" \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  -H "Content-Type: application/json" \
  -H "HTTP-Referer: https://nexora.app" \
  -H "X-Title: Nexora AI Tutor" \
  -d '{
    "model": "google/gemini-2.0-flash-001",
    "messages": [
      {
        "role": "system",
        "content": "You are Nexora AI Tutor, an adaptive educational assistant. Explain concepts clearly, encourage learning, provide examples, adjust difficulty based on student understanding. Use markdown formatting."
      },
      {"role": "user", "content": "Explain quadratic equations with an example"}
    ]
  }' | jq '.choices[0].message.content'
```

---

### Stage 8 — Roadmap Progress: Verify Node Tracking

```bash
# Check completed nodes for a user + topic
firebase firestore:get "roadmap_progress/<UID>__<PROGRESS_KEY>"

# Expected fields:
# completedNodeIds: ["node_1", "node_3", ...]
# masteryProgress: 0.4
# totalNodes: 10
# completedCount: 4

# View append-only completion log
firebase firestore:query "completed_nodes" \
  --where "uid=<UID>" --order-by "completedAt,desc" --limit 10
```

---

### Full Pipeline Health Check (One-Liner)

Run all 8 Firestore collection checks for a user at once:

```bash
UID="<paste-real-uid-here>"

for col in \
  "users/$UID" \
  "progress/$UID" \
  "leaderboards/$UID" \
  "ai_analysis/$UID"; do
  echo "▶ $col"
  firebase firestore:get "$col" 2>&1 | head -5
  echo "---"
done

for query in \
  "quiz_results|uid=$UID|50" \
  "quiz_sessions|uid=$UID|50" \
  "topic_mastery|uid=$UID|40" \
  "chat_sessions|uid=$UID|10"; do
  IFS='|' read -r c w l <<< "$query"
  echo "▶ $c (where $w, limit $l)"
  firebase firestore:query "$c" --where "$w" --limit "$l" 2>&1 | \
    python3 -c "import sys,json; d=json.load(sys.stdin); print(f'  → {len(d)} docs found')" 2>/dev/null || echo "  → query failed"
  echo "---"
done
```

---

### Common Issues & Fixes

| Symptom | Likely Cause | Fix |
|---|---|---|
| Analytics screen shows generic data | `GEMINI_API_KEY` not set | Check `ApiConfig.printKeyStatus()` output at startup |
| Cache never refreshes | `ai_analysis/<UID>` doc is < 10 min old | `firebase firestore:delete "ai_analysis/<UID>" --yes` |
| `quiz_sessions` returns 0 docs | Missing Firestore index | Add composite index: `uid ASC` on `quiz_sessions` |
| TeachBack questions are generic | Transcript is too short | Ensure voice recording is > 10 seconds |
| OpenRouter 429 errors | Rate limit hit | Use a paid OpenRouter tier or add retry delay |
| Groq transcription fails | `GROQ_API_KEY` not set | Check key status; Sarvam is the fallback STT |
| `topic_mastery` always empty | Adaptive sessions not saving | Check `AdaptiveLearningFirestoreService` write logs |

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK `^3.7.0`
- Dart SDK `^3.7.0`
- Firebase project with Firestore, Auth, Storage, Messaging enabled
- API keys (see above)

### Installation

```bash
# 1. Clone the repository
git clone <repo-url>
cd nexora

# 2. Install dependencies
flutter pub get

# 3. Configure Firebase
# Place your google-services.json (Android) and GoogleService-Info.plist (iOS)
# in the appropriate platform directories

# 4. Set up dev keys
# Edit lib/core/config/dev_keys.dart with your actual API keys

# 5. Run the app
flutter run
```

### Build

```bash
# Android APK
flutter build apk --release \
  --dart-define=OPENROUTER_API_KEY=... \
  --dart-define=GEMINI_API_KEY=...

# iOS
flutter build ios --release \
  --dart-define=OPENROUTER_API_KEY=... \
  --dart-define=GEMINI_API_KEY=...
```

---

## 🗄️ Firestore Data Model

```
users/{uid}
  displayName, email, photoUrl, createdAt, subjects, ...

chat_sessions/{sessionId}
  uid, lastUpdated
  └─ messages/{msgId}
       content, role, timestamp

adaptive_sessions/{sessionId}
  uid, topicId, accuracy, masteryScore, difficulty, ...

topic_mastery/{uid_topicId}
  masteryScore, tier, sessionCount, ...

roadmap_progress/{uid__progressKey}
  completedNodeIds[], masteryProgress, totalNodes, ...

completed_nodes/{docId}
  uid, progressKey, nodeId, completedAt

teachback_sessions/{sessionId}
  uid, topic, conceptualScore, clarityScore, masteryLevel, ...

ai_analysis/{uid}
  overallLevel, strengths[], weaknesses[], roadmap[], generatedAt, ...

quiz_sessions/{sessionId}
  uid, topic, score, correctCount, totalCount, ...

colearn_matches/{matchId}
  uid1, uid2, skill, status, ...

contests/{contestId}
  title, questions[], startTime, ...

leaderboard_entries/{entryId}
  uid, xp, rank, contestId, ...
```

---

## 🛠️ Tech Stack

| Category | Technology |
|---|---|
| **Framework** | Flutter 3.7+ / Dart 3.7+ |
| **State Management** | Provider (`ChangeNotifier`) |
| **Backend** | Firebase (Firestore, Auth, Storage, Messaging, Analytics, Crashlytics) |
| **AI (Chat & TeachBack)** | OpenRouter API → Google Gemini 2.0 Flash |
| **AI (Analytics)** | Google Generative Language API → Gemini 2.0 Flash |
| **Speech-to-Text** | Groq Whisper (`whisper-large-v3-turbo`) |
| **TTS / Regional STT** | Sarvam AI |
| **Quiz Questions** | QuizAPI |
| **Video Calls** | Agora RTC Engine |
| **Charts** | fl_chart, percent_indicator |
| **Animations** | flutter_animate, Lottie |
| **Markdown Rendering** | flutter_markdown |
| **Notifications** | flutter_local_notifications + Firebase Messaging |
| **Audio Recording** | record package |
| **Fonts** | Google Fonts |
| **Navigation** | Named routes via Navigator 1.0 |

---

## 📝 Notes

- **Offline Mode:** If `OPENROUTER_API_KEY` is not set, the AI Tutor returns a graceful offline message instead of crashing.
- **Firestore Resilience:** Chat messages are saved asynchronously; if Firestore write fails, the in-memory chat continues uninterrupted.
- **Analytics Caching:** Gemini analysis is cached in Firestore for 10 minutes to avoid excessive API calls and latency.
- **Adaptive Engine:** The engine is a pure Dart class with no Flutter dependencies — fully unit-testable in isolation.

---

*Built with ❤️ using Flutter + Firebase + OpenRouter + Gemini*
