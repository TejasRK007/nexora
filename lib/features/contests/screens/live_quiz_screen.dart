import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/contest_question_model.dart';
import '../providers/live_quiz_provider.dart';
import 'contest_result_screen.dart';
import '../widgets/live_leaderboard_panel.dart';
import '../widgets/contest_chat_panel.dart';

/// The core live quiz battle screen.
class LiveQuizScreen extends StatefulWidget {
  const LiveQuizScreen({super.key});

  @override
  State<LiveQuizScreen> createState() => _LiveQuizScreenState();
}

class _LiveQuizScreenState extends State<LiveQuizScreen> {
  bool _showLeaderboard = false;
  bool _showChat = false;
  bool _didNavigateToResults = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LiveQuizProvider>();
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';

    // Finish → navigate to results
    if (provider.isFinished && !_didNavigateToResults) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _didNavigateToResults) return;
        _didNavigateToResults = true;
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, a1, a2) => ContestResultScreen(
              participants: provider.participants,
              myUid: uid,
              xpEarned: provider.awardedXp,
              contestTitle: provider.contest?.title ?? 'Contest',
            ),
            transitionsBuilder: (_, a1, __, child) =>
                FadeTransition(opacity: a1, child: child),
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      });
    }

    // Countdown
    if (provider.isCountingDown) {
      return _CountdownScreen(seconds: provider.countdownSeconds);
    }

    // Loading
    if (provider.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Error
    if (provider.error != null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 56, color: AppColors.error),
              const SizedBox(height: 12),
              Text(provider.error!, style: AppTypography.bodyMedium,
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final question = provider.currentQuestion;
    if (question == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 16),
              Text('Syncing contest…', style: AppTypography.caption),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildTopBar(provider, uid),
                _buildProgressBar(provider),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        _buildTimerRing(provider),
                        const SizedBox(height: 20),
                        _buildQuestion(question, provider),
                        const SizedBox(height: 16),
                        _buildAnswerOptions(question, provider, uid),
                        if (provider.showExplanation &&
                            question.explanation != null)
                          _buildExplanation(question.explanation!),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Leaderboard slide panel
            if (_showLeaderboard)
              _SidePanel(
                onClose: () => setState(() => _showLeaderboard = false),
                child: LiveLeaderboardPanel(
                    participants: provider.participants, myUid: uid),
              ),

            // Chat slide panel
            if (_showChat && provider.contest != null)
              _SidePanel(
                onClose: () => setState(() => _showChat = false),
                child: ContestChatPanel(
                  contestId: provider.contest!.id,
                  messages: provider.chatMessages,
                  uid: uid,
                  displayName: provider.myParticipant?.displayName ?? 'Player',
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Top Bar ────────────────────────────────────────────
  Widget _buildTopBar(LiveQuizProvider provider, String uid) {
    final score = provider.myParticipant?.score ?? 0;
    final streak = provider.myParticipant?.streak ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          // Score
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDim]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded,
                    size: 14, color: Colors.white),
                const SizedBox(width: 4),
                Text('$score',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Streak
          if (streak > 0)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      size: 14, color: AppColors.warning),
                  const SizedBox(width: 4),
                  Text('x$streak',
                      style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ).animate().scale(duration: 200.ms),
          const Spacer(),
          // Leaderboard button
          IconButton(
            icon: const Icon(Icons.leaderboard_rounded),
            color: AppColors.primary,
            onPressed: () =>
                setState(() => _showLeaderboard = !_showLeaderboard),
          ),
          // Chat button
          IconButton(
            icon: const Icon(Icons.chat_rounded),
            color: AppColors.onSurfaceVariant,
            onPressed: () =>
                setState(() => _showChat = !_showChat),
          ),
        ],
      ),
    );
  }

  // ── Progress Bar ───────────────────────────────────────
  Widget _buildProgressBar(LiveQuizProvider provider) {
    return LinearPercentIndicator(
      percent: provider.progress.clamp(0.0, 1.0),
      lineHeight: 4,
      backgroundColor: AppColors.surfaceLight,
      progressColor: AppColors.primary,
      padding: EdgeInsets.zero,
      animation: true,
      animationDuration: 300,
    );
  }

  // ── Timer Ring ─────────────────────────────────────────
  Widget _buildTimerRing(LiveQuizProvider provider) {
    final maxSeconds = provider.contest?.secondsPerQuestion ?? 30;
    final left = provider.questionSecondsLeft;
    final fraction = maxSeconds <= 0 ? 0.0 : (left / maxSeconds).clamp(0.0, 1.0);
    final isUrgent = left <= 5;

    return CircularPercentIndicator(
      key: ValueKey(
        '${provider.currentIndex}_${provider.contest?.questionEndsAt?.millisecondsSinceEpoch}',
      ),
      radius: 44,
      lineWidth: 6,
      percent: fraction,
      backgroundColor: AppColors.surfaceLight,
      progressColor: isUrgent ? AppColors.error : AppColors.primary,
      center: Text(
        '$left',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: isUrgent ? AppColors.error : AppColors.onSurface,
        ),
      ),
      animation: false,
    );
  }

  // ── Question ───────────────────────────────────────────
  Widget _buildQuestion(
      ContestQuestion question, LiveQuizProvider provider) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Q${provider.currentIndex + 1} / ${provider.totalQuestions}',
              style: AppTypography.caption,
            ),
            const SizedBox(width: 8),
            _DifficultyBadge(difficulty: question.difficulty),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                question.category,
                style:
                    AppTypography.labelSmall.copyWith(fontSize: 10),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            question.question,
            style: AppTypography.h4.copyWith(height: 1.5),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    )
        .animate(key: ValueKey(provider.currentIndex))
        .fadeIn(duration: 300.ms)
        .slideY(begin: -0.06);
  }

  // ── Answer Options ─────────────────────────────────────
  Widget _buildAnswerOptions(
    ContestQuestion question,
    LiveQuizProvider provider,
    String uid,
  ) {
    final entries = question.answerEntries;
    return Column(
      children: entries.asMap().entries.map((e) {
        final idx = e.key;
        final key = e.value.key;
        final text = e.value.value;
        final isSelected = provider.selectedAnswer == key;
        final isCorrect = question.isCorrect(key);
        final answered = provider.answered;

        Color bgColor = AppColors.surface;
        Color borderColor = AppColors.border;
        Widget? trailingIcon;

        if (answered) {
          if (isCorrect) {
            bgColor = AppColors.success.withValues(alpha: 0.12);
            borderColor = AppColors.success;
            trailingIcon = const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 20);
          } else if (isSelected && !isCorrect) {
            bgColor = AppColors.error.withValues(alpha: 0.1);
            borderColor = AppColors.error;
            trailingIcon = const Icon(Icons.cancel_rounded,
                color: AppColors.error, size: 20);
          }
        } else if (isSelected) {
          bgColor = AppColors.primary.withValues(alpha: 0.1);
          borderColor = AppColors.primary;
        }

        return GestureDetector(
          onTap: answered
              ? null
              : () => provider.selectAnswer(key, uid),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isSelected && !answered
                        ? AppColors.primary
                        : AppColors.surfaceLight,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      key.toUpperCase(),
                      style: TextStyle(
                        color: isSelected && !answered
                            ? Colors.white
                            : AppColors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text, style: AppTypography.bodyMedium),
                ),
                if (trailingIcon != null) trailingIcon,
              ],
            ),
          ),
        )
            .animate(
              key: ValueKey('${provider.currentIndex}_$idx'),
              delay: Duration(milliseconds: 60 * idx),
            )
            .fadeIn()
            .slideX(begin: 0.05);
      }).toList(),
    );
  }

  // ── Explanation ────────────────────────────────────────
  Widget _buildExplanation(String explanation) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_rounded,
              color: AppColors.warning, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              explanation,
              style:
                  AppTypography.bodySmall.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.08);
  }
}

// ══════════════════════════════════════════════════════════
// Countdown Screen
// ══════════════════════════════════════════════════════════
class _CountdownScreen extends StatelessWidget {
  final int seconds;
  const _CountdownScreen({required this.seconds});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🚀 Get Ready!',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 32),
            Text(
              seconds == 0 ? 'GO!' : '$seconds',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 96,
                fontWeight: FontWeight.w900,
              ),
            )
                .animate(key: ValueKey(seconds))
                .scale(
                  begin: const Offset(1.5, 1.5),
                  end: const Offset(1.0, 1.0),
                  duration: 400.ms,
                  curve: Curves.elasticOut,
                )
                .fadeIn(duration: 200.ms),
            const SizedBox(height: 24),
            Text(
              'Contest is starting...',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
// Slide Panel (shared by leaderboard + chat)
// ══════════════════════════════════════════════════════════
class _SidePanel extends StatelessWidget {
  final Widget child;
  final VoidCallback onClose;
  const _SidePanel({required this.child, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.4),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius:
                BorderRadius.horizontal(left: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                child: Row(
                  children: [
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: onClose,
                    ),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ).animate().slideX(begin: 1.0, duration: 300.ms, curve: Curves.easeOut);
  }
}

// ── Difficulty Badge ──────────────────────────────────────
class _DifficultyBadge extends StatelessWidget {
  final String difficulty;
  const _DifficultyBadge({required this.difficulty});

  Color get color {
    switch (difficulty.toLowerCase()) {
      case 'hard':
        return AppColors.error;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        difficulty,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
