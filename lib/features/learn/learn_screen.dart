import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../navigation/app_router.dart';

/// Learn Screen — Premium hub with 4 AI learning modules.
class LearnScreen extends StatelessWidget {
  final void Function(int index)? onSwitchTab;
  const LearnScreen({super.key, this.onSwitchTab});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text('AI Learning Hub', style: AppTypography.h1).animate().fadeIn(duration: 400.ms),
            const SizedBox(height: 4),
            Text('Personalized intelligence that adapts to you.', style: AppTypography.caption.copyWith(fontSize: 13)),
            const SizedBox(height: 24),
            _moduleCard(
              context, 0, Icons.route_rounded, 'Smart Learning Roadmap',
              'Search your profile subjects, then open a roadmap.sh–style learning path.',
              [const Color(0xFF1538C2), const Color(0xFF0F2A9E)],
              'AI POWERED', Icons.auto_awesome_rounded,
              ['Personalized', 'Step-by-step', 'Adaptive'],
              () => Navigator.pushNamed(context, AppRouter.roadmapHub),
            ),
            const SizedBox(height: 16),
            _moduleCard(
              context, 1, Icons.smart_toy_rounded, 'Nexora AI Tutor',
              'Ask doubts, get instant explanations, step-by-step solutions and concept breakdowns.',
              [const Color(0xFF3949AB), const Color(0xFF1A237E)],
              'CONVERSATIONAL', Icons.chat_rounded,
              ['Instant help', 'Multi-level', 'Voice ready'],
              () => Navigator.pushNamed(context, AppRouter.tutorChat),
            ),
            const SizedBox(height: 16),
            _moduleCard(
              context, 2, Icons.psychology_rounded, 'TeachBack AI',
              'Explain what you learned in your own words. AI analyzes and tests your understanding.',
              [const Color(0xFF00897B), const Color(0xFF004D40)],
              'ACTIVE RECALL', Icons.lightbulb_rounded,
              ['Confidence score', 'Weak spots', 'Follow-ups'],
              () => Navigator.pushNamed(context, AppRouter.teachback),
            ),
            const SizedBox(height: 16),
            _moduleCard(
              context, 3, Icons.emoji_events_rounded, 'Nexora Adaptive Challenge',
              'Topic-first quizzes that scale difficulty from accuracy, pace, and mastery — with XP and streaks.',
              [const Color(0xFF5E35B1), const Color(0xFF311B92)],
              'ADAPTIVE', Icons.bolt_rounded,
              ['Mastery tiers', 'Live difficulty', 'Weak-concept drills'],
              () => Navigator.pushNamed(context, AppRouter.adaptiveQuiz),
            ),
            const SizedBox(height: 16),
            _moduleCard(
              context, 4, Icons.timer_outlined, 'Pomodoro Focus',
              'Immersive 25-minute deep work, guided breaks, streaks, and productivity synced to your profile.',
              [const Color(0xFF1A237E), const Color(0xFF0D47A1)],
              'FOCUS', Icons.self_improvement_rounded,
              ['Classic Pomodoro', 'Notifications', 'Firestore stats'],
              () => Navigator.pushNamed(context, AppRouter.pomodoroFocus),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _moduleCard(BuildContext context, int i, IconData icon, String title, String sub,
      List<Color> colors, String chip, IconData chipIcon, List<String> stats, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Stack(
          children: [
            Positioned(top: -20, right: -20, child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06)))),
            Positioned(bottom: -30, left: -10, child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.04)))),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.2))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(chipIcon, size: 12, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(chip, style: AppTypography.labelSmall.copyWith(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 9, letterSpacing: 0.8)),
                      ]),
                    ),
                    const Spacer(),
                    Container(width: 34, height: 34, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18)),
                  ]),
                  const SizedBox(height: 18),
                  Container(width: 52, height: 52,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 2)]),
                    child: Icon(icon, color: Colors.white, size: 28)),
                  const SizedBox(height: 16),
                  Text(title, style: AppTypography.h3.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(sub, style: AppTypography.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.8), height: 1.4, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 16),
                  Row(children: stats.map((s) => Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text(s, style: AppTypography.labelSmall.copyWith(color: Colors.white.withValues(alpha: 0.9), fontSize: 9, fontWeight: FontWeight.w500)),
                  )).toList()),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate(delay: Duration(milliseconds: 100 + i * 100)).fadeIn(duration: 400.ms).slideY(begin: 0.06, end: 0);
  }
}
