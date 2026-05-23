import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'app.dart';

import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/ai_service.dart';
import 'repositories/auth_repository.dart';
import 'repositories/data_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/data_provider.dart';
import 'providers/ai_chat_provider.dart';

// ── Colearn ──
import 'features/colearn/services/colearn_firestore_service.dart';
import 'features/colearn/services/matching_service.dart';
import 'features/colearn/services/agora_service.dart';
import 'features/colearn/services/call_invitation_service.dart';
import 'features/colearn/providers/skill_provider.dart';
import 'features/colearn/providers/matching_provider.dart';
import 'features/colearn/providers/exchange_provider.dart';
import 'features/colearn/providers/colearn_chat_provider.dart';
import 'features/colearn/providers/call_provider.dart';
import 'features/colearn/providers/progress_provider.dart';
import 'features/colearn/providers/call_invitation_provider.dart';

// ── Contests ──
import 'features/contests/services/quiz_api_service.dart';
import 'features/contests/services/contest_firestore_service.dart';
import 'features/contests/providers/contest_provider.dart';
import 'features/contests/providers/live_quiz_provider.dart';
import 'features/contests/providers/leaderboard_provider.dart';
import 'features/analytics/services/analytics_aggregation_service.dart';
import 'features/analytics/services/student_analysis_service.dart';
import 'features/analytics/providers/analytics_provider.dart';

// ── Adaptive Challenge (topic mastery) ──
import 'features/learn/adaptive/services/adaptive_learning_firestore_service.dart';
import 'features/learn/adaptive/services/adaptive_engine_service.dart';
import 'features/learn/adaptive/services/adaptive_question_pool_service.dart';
import 'features/learn/adaptive/providers/adaptive_progress_provider.dart';
import 'features/learn/adaptive/providers/mastery_provider.dart';
import 'features/learn/adaptive/providers/adaptive_quiz_provider.dart';
import 'features/learn/pomodoro/pomodoro_service.dart';
import 'features/learn/pomodoro/pomodoro_provider.dart';

import 'core/config/api_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Log which API keys are loaded (debug mode only, keys are masked)
  ApiConfig.printKeyStatus();

  await PomodoroService.initializeNotifications();

  final authService = AuthService();
  final firestoreService = FirestoreService();
  final aiService = AiService();

  final authRepository = AuthRepository(authService, firestoreService);
  final dataRepository = DataRepository(firestoreService);

  // ── Colearn services ──
  final colearnFirestoreService = ColearnFirestoreService();
  final matchingService = MatchingService();
  final agoraService = AgoraService();
  final callInvitationService = CallInvitationService();

  // ── Contests services ──
  final quizApiService = QuizApiService();
  final adaptiveLearningFirestore = AdaptiveLearningFirestoreService();
  final adaptiveEngineService = AdaptiveEngineService();
  final adaptiveQuestionPoolService = AdaptiveQuestionPoolService(
    FirebaseFirestore.instance,
    quizApiService,
  );
  final contestFirestoreService = ContestFirestoreService();
  final analyticsAggregationService = AnalyticsAggregationService();
  final studentAnalysisService = StudentAnalysisService();
  final pomodoroService = PomodoroService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(authRepository, firestoreService)),
        ChangeNotifierProvider(create: (_) => DataProvider(dataRepository)),
        ChangeNotifierProvider(create: (_) => AiChatProvider(aiService)),
        ChangeNotifierProvider(create: (_) => AdaptiveProgressProvider(adaptiveLearningFirestore)),
        ChangeNotifierProvider(create: (_) => MasteryProvider(adaptiveLearningFirestore)),
        ChangeNotifierProvider(
          create: (_) => AdaptiveQuizProvider(
            adaptiveEngineService,
            adaptiveLearningFirestore,
            adaptiveQuestionPoolService,
          ),
        ),
        ChangeNotifierProvider(create: (_) => PomodoroProvider(pomodoroService)),
        // ── Colearn Providers ──
        ChangeNotifierProvider(create: (_) => SkillProvider(colearnFirestoreService)),
        ChangeNotifierProvider(create: (_) => MatchingProvider(colearnFirestoreService, matchingService)),
        ChangeNotifierProvider(create: (_) => ExchangeProvider(colearnFirestoreService)),
        ChangeNotifierProvider(create: (_) => ColearnChatProvider(colearnFirestoreService)),
        ChangeNotifierProvider(create: (_) => CallProvider(agoraService, colearnFirestoreService)),
        ChangeNotifierProvider(create: (_) => ProgressProvider(colearnFirestoreService)),
        ChangeNotifierProvider(create: (_) => CallInvitationProvider(callInvitationService)),
        // ── Contests Providers ──
        ChangeNotifierProvider(create: (_) => ContestProvider(contestFirestoreService, quizApiService)),
        ChangeNotifierProvider(create: (_) => LiveQuizProvider(quizApiService, contestFirestoreService)),
        ChangeNotifierProvider(create: (_) => LeaderboardProvider(contestFirestoreService)),
        ChangeNotifierProvider(
          create: (_) => AnalyticsProvider(
            analyticsAggregationService,
            studentAnalysisService,
          ),
        ),
      ],
      child: const NexoraApp(),
    ),
  );
}
