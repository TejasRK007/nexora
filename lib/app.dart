import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'navigation/app_router.dart';
import 'shared/models/subject_model.dart';
import 'features/splash/splash_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/auth/auth_screen.dart';
import 'features/path/choose_path_screen.dart';
import 'features/diagnostic/diagnostic_screen.dart';
import 'features/home/home_shell.dart';
import 'features/learning/learning_module_screen.dart';
import 'features/learning/learning_path_screen.dart';
import 'features/quiz/quiz_screen.dart';
import 'features/tutor/tutor_chat_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/subject/subject_detail_screen.dart';
import 'features/learn/roadmap/roadmap_provider.dart';
import 'features/learn/roadmap/roadmap_service.dart';
import 'features/learn/roadmap/roadmap_hub_screen.dart';
import 'features/learn/roadmap/smart_roadmap_screen.dart';
import 'features/learn/teachback_screen.dart';
import 'features/learn/adaptive_quiz_screen.dart';
import 'features/learn/adaptive/adaptive_quiz_session_screen.dart';
import 'features/learn/pomodoro/pomodoro_focus_screen.dart';
// ── Colearn Screens ──
import 'features/colearn/screens/skill_profile_setup_screen.dart';
import 'features/colearn/screens/discover_peers_screen.dart';
import 'features/colearn/screens/peer_profile_screen.dart';
import 'features/colearn/screens/exchange_requests_screen.dart';
import 'features/colearn/screens/colearn_chat_screen.dart';
import 'features/colearn/screens/video_call_screen.dart';
import 'features/colearn/screens/learning_session_screen.dart';
import 'features/colearn/screens/review_screen.dart';
import 'features/colearn/screens/colearn_progress_screen.dart';
// ── Contests Screens ──
import 'features/contests/screens/contests_screen.dart';
import 'features/analytics/screens/analytics_dashboard_screen.dart';

/// Nexora App — Root widget with named route navigation
class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'Nexora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: AppRouter.splash,
      routes: {
        AppRouter.splash:        (ctx) => const SplashScreen(),
        AppRouter.onboarding:    (ctx) => const OnboardingScreen(),
        AppRouter.auth:          (ctx) => const AuthScreen(),
        AppRouter.choosePath:    (ctx) => const ChoosePathScreen(),
        AppRouter.diagnostic:    (ctx) => const DiagnosticScreen(),
        AppRouter.home:          (ctx) => const HomeShell(),
        AppRouter.learning:      (ctx) => const LearningModuleScreen(),
        AppRouter.learningPath:  (ctx) => const LearningPathScreen(),
        AppRouter.tutorChat:     (ctx) => const TutorChatScreen(),
        AppRouter.notifications: (ctx) => const NotificationsScreen(),
        AppRouter.roadmapHub:     (ctx) => const RoadmapHubScreen(),
        AppRouter.roadmap:        (ctx) => ChangeNotifierProvider(
          create: (_) => RoadmapProvider(RoadmapService()),
          child: const SmartRoadmapScreen(),
        ),
        AppRouter.teachback:      (ctx) => const TeachBackScreen(),
        AppRouter.adaptiveQuiz:   (ctx) => const AdaptiveQuizScreen(),
        AppRouter.pomodoroFocus:  (ctx) => const PomodoroFocusScreen(),
        // ── Colearn Routes ──
        AppRouter.colearnProfile:   (ctx) => const SkillProfileSetupScreen(),
        AppRouter.discoverPeers:    (ctx) => const DiscoverPeersScreen(),
        AppRouter.exchangeRequests: (ctx) => const ExchangeRequestsScreen(),
        AppRouter.learningSession:  (ctx) => const LearningSessionScreen(),
        AppRouter.colearnProgress:  (ctx) => const ColearnProgressScreen(),
        // ── Contests Route ──
        AppRouter.contests:         (ctx) => const ContestsScreen(),
        AppRouter.analyticsDashboard: (ctx) => const AnalyticsDashboardScreen(),
      },
      // onGenerateRoute handles screens that need typed route arguments.
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case AppRouter.quiz:
            final args = settings.arguments as Map<String, dynamic>?;
            return MaterialPageRoute(
              builder: (_) => QuizScreen(
                subjectId: args?['subjectId'] as String? ?? 'math',
                subjectName: args?['subjectName'] as String? ?? 'Mathematics',
              ),
            );

          case AppRouter.adaptiveQuizSession:
            final args = settings.arguments as Map<String, dynamic>?;
            return MaterialPageRoute(
              builder: (_) => AdaptiveQuizSessionScreen(
                topicId: args?['topicId'] as String? ?? 'algebra',
              ),
            );

          case AppRouter.subjectDetail:
            final args = settings.arguments as Map<String, dynamic>?;
            final subject = args?['subject'] as SubjectModel?;
            if (subject == null) return null;
            return MaterialPageRoute(
              builder: (_) => SubjectDetailScreen(subject: subject),
            );

          // ── Colearn routes needing arguments ──
          case AppRouter.peerProfile:
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const PeerProfileScreen(),
            );

          case AppRouter.colearnChat:
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const ColearnChatScreen(),
            );

          case AppRouter.videoCall:
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const VideoCallScreen(),
            );

          case AppRouter.colearnReview:
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const ReviewScreen(),
            );

          default:
            return null;
        }
      },
    );
  }
}
