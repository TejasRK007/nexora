import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/data_provider.dart';
import 'package:provider/provider.dart';
import '../../shared/models/subject_model.dart';
import '../../shared/models/question_model.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../shared/widgets/nexora_card.dart';
import '../../navigation/app_router.dart';

/// Diagnostic Screen — Subject selection → Adaptive quiz → Results
class DiagnosticScreen extends StatefulWidget {
  const DiagnosticScreen({super.key});

  @override
  State<DiagnosticScreen> createState() => _DiagnosticScreenState();
}

class _DiagnosticScreenState extends State<DiagnosticScreen> {
  // Phase: 0 = subject selection, 1 = quiz, 2 = results
  int _phase = 0;
  String? _selectedSubjectId;
  List<QuestionModel> _questions = [];
  int _currentQuestion = 0;
  int? _selectedOption;
  bool _showExplanation = false;
  int _correctCount = 0;
  int _easyCorrect = 0;
  int _mediumCorrect = 0;
  int _hardCorrect = 0;
  final Stopwatch _stopwatch = Stopwatch();

  // Adaptive difficulty tracking
  int _consecutiveCorrect = 0;
  int _consecutiveWrong = 0;
  QuestionDifficulty _currentDifficulty = QuestionDifficulty.easy;

  void _selectSubject(String subjectId) async {
    // Show loading
    setState(() => _phase = -1);
    
    final allQuestions = await context.read<DataProvider>().getQuestionsForSubject(subjectId);
    
    setState(() {
      _selectedSubjectId = subjectId;
      // Sort by difficulty and pick adaptively
      _questions = _buildAdaptiveQuestionSet(allQuestions);
      _phase = 1;
      _stopwatch.start();
    });
  }

  List<QuestionModel> _buildAdaptiveQuestionSet(List<QuestionModel> pool) {
    // Start with easy, build up — select 15 questions
    final easy = pool.where((q) => q.difficulty == QuestionDifficulty.easy).toList();
    final medium = pool.where((q) => q.difficulty == QuestionDifficulty.medium).toList();
    final hard = pool.where((q) => q.difficulty == QuestionDifficulty.hard).toList();

    // Initial mix: 5 easy, 5 medium, 5 hard
    final questions = <QuestionModel>[];
    questions.addAll(easy.take(5));
    questions.addAll(medium.take(5));
    questions.addAll(hard.take(5));
    return questions;
  }

  void _selectOption(int index) {
    if (_showExplanation) return;
    setState(() {
      _selectedOption = index;
    });
  }

  void _submitAnswer() {
    if (_selectedOption == null) return;

    final question = _questions[_currentQuestion];
    final isCorrect = _selectedOption == question.correctIndex;

    setState(() {
      _showExplanation = true;
      if (isCorrect) {
        _correctCount++;
        _consecutiveCorrect++;
        _consecutiveWrong = 0;

        switch (question.difficulty) {
          case QuestionDifficulty.easy:
            _easyCorrect++;
            break;
          case QuestionDifficulty.medium:
            _mediumCorrect++;
            break;
          case QuestionDifficulty.hard:
            _hardCorrect++;
            break;
        }

        // Adaptive: increase difficulty after 3 consecutive correct
        if (_consecutiveCorrect >= 3) {
          if (_currentDifficulty == QuestionDifficulty.easy) {
            _currentDifficulty = QuestionDifficulty.medium;
          } else if (_currentDifficulty == QuestionDifficulty.medium) {
            _currentDifficulty = QuestionDifficulty.hard;
          }
          _consecutiveCorrect = 0;
        }
      } else {
        _consecutiveWrong++;
        _consecutiveCorrect = 0;

        // Adaptive: decrease difficulty after 3 consecutive wrong
        if (_consecutiveWrong >= 3) {
          if (_currentDifficulty == QuestionDifficulty.hard) {
            _currentDifficulty = QuestionDifficulty.medium;
          } else if (_currentDifficulty == QuestionDifficulty.medium) {
            _currentDifficulty = QuestionDifficulty.easy;
          }
          _consecutiveWrong = 0;
        }
      }
    });
  }

  void _nextQuestion() {
    if (_currentQuestion < _questions.length - 1) {
      setState(() {
        _currentQuestion++;
        _selectedOption = null;
        _showExplanation = false;
      });
    } else {
      _stopwatch.stop();
      setState(() => _phase = 2);
    }
  }

  double get _masteryScore {
    // Weighted score: easy=1x, medium=2x, hard=3x
    final weightedScore = _easyCorrect * 1.0 + _mediumCorrect * 2.0 + _hardCorrect * 3.0;
    final maxPossible = 5 * 1.0 + 5 * 2.0 + 5 * 3.0; // 5+10+15 = 30
    return (weightedScore / maxPossible).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _phase == 0
              ? _buildSubjectSelection()
              : _phase == -1
                  ? const Center(child: CircularProgressIndicator())
                  : _phase == 1
                      ? _buildQuiz()
                      : _buildResults(),
        ),
      ),
    );
  }

  // ── Phase 0: Subject Selection (EduMind Style) ──
  Widget _buildSubjectSelection() {
    final levels = [4, 2, 5, 1, 3]; // dummy levels per subject

    return Padding(
      key: const ValueKey('subjects'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          // Header with logo
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('N', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.onPrimary))),
              ),
              const SizedBox(width: 12),
              Text('Nexora', style: AppTypography.h3.copyWith(fontSize: 18)),
              const Spacer(),
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: const Icon(Icons.notifications_outlined, color: AppColors.onSurface, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text('Select Subject', style: AppTypography.h1)
              .animate()
              .fadeIn(duration: 400.ms),
          const SizedBox(height: 6),
          Text(
            'Choose a discipline to focus your learning session.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.onSurfaceVariant, height: 1.4),
          ).animate(delay: 100.ms).fadeIn(duration: 400.ms),
          const SizedBox(height: 22),
          Expanded(
            child: StreamBuilder<List<SubjectModel>>(
              stream: context.read<DataProvider>().getSubjectsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final subjects = snapshot.data ?? [];
                if (subjects.isEmpty) {
                  return const Center(child: Text('No subjects available.'));
                }
                return ListView.separated(
                  itemCount: subjects.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final subject = subjects[index];
                    return _buildSubjectCard(subject, index, levels[index % levels.length]);
                  },
                );
              }
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(subjectModel, int index, int level) {
    final iconMap = {
      'calculate': Icons.calculate_rounded,
      'science': Icons.science_rounded,
      'menu_book': Icons.menu_book_rounded,
      'history_edu': Icons.history_edu_rounded,
      'computer': Icons.computer_rounded,
    };
    final isFirst = index == 0;
    final masteryPct = (subjectModel.masteryScore * 100).round();

    return GestureDetector(
      onTap: () => _selectSubject(subjectModel.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isFirst ? AppColors.primaryMuted : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFirst ? AppColors.primary.withValues(alpha: 0.5) : AppColors.border,
            width: isFirst ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: isFirst ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                iconMap[subjectModel.icon] ?? Icons.book_rounded,
                color: AppColors.primary, size: 24,
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(subjectModel.name, style: AppTypography.h4),
                      if (isFirst) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.auto_awesome_rounded, size: 10, color: AppColors.onPrimary),
                              const SizedBox(width: 3),
                              Text('AI Lock', style: AppTypography.labelSmall.copyWith(
                                color: AppColors.onPrimary, fontSize: 9, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('$masteryPct% Mastery', style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                  )),
                ],
              ),
            ),
            // Level badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text('Level $level', style: AppTypography.labelSmall.copyWith(
                color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    ).animate(delay: Duration(milliseconds: 100 * index)).fadeIn(duration: 300.ms).slideX(begin: 0.05, end: 0);
  }

  // ── Phase 1: Quiz ──
  Widget _buildQuiz() {
    final question = _questions[_currentQuestion];
    final progress = (_currentQuestion + 1) / _questions.length;

    return Padding(
      key: ValueKey('quiz_$_currentQuestion'),
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),

          // Header row
          Row(
            children: [
              // Back button
              GestureDetector(
                onTap: () {
                  if (_currentQuestion > 0) {
                    setState(() {
                      _currentQuestion--;
                      _selectedOption = null;
                      _showExplanation = false;
                    });
                  }
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.onSurface),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Question ${_currentQuestion + 1} of ${_questions.length}',
                      style: AppTypography.labelMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      question.topic,
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              // Difficulty badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _difficultyColor(question.difficulty).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _difficultyColor(question.difficulty).withValues(alpha: 0.4)),
                ),
                child: Text(
                  question.difficulty.name.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: _difficultyColor(question.difficulty),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 6,
            ),
          ),

          const SizedBox(height: 28),

          // Question text
          Text(
            question.question,
            style: AppTypography.h2.copyWith(height: 1.4),
          ).animate(key: ValueKey('q_$_currentQuestion')).fadeIn(duration: 300.ms),

          const SizedBox(height: 24),

          // Options
          Expanded(
            child: ListView.separated(
              itemCount: question.options.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _buildOption(question, index);
              },
            ),
          ),

          // Explanation
          if (_showExplanation) ...[
            NexoraCard(
              color: _selectedOption == question.correctIndex
                  ? AppColors.success.withValues(alpha: 0.1)
                  : AppColors.error.withValues(alpha: 0.1),
              border: Border.all(
                color: _selectedOption == question.correctIndex
                    ? AppColors.success.withValues(alpha: 0.3)
                    : AppColors.error.withValues(alpha: 0.3),
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _selectedOption == question.correctIndex
                        ? Icons.check_circle_rounded
                        : Icons.info_rounded,
                    color: _selectedOption == question.correctIndex
                        ? AppColors.success
                        : AppColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      question.explanation,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.onSurface,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.1, end: 0),
            const SizedBox(height: 12),
          ],

          // Action button
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: NexoraButton(
              label: _showExplanation
                  ? (_currentQuestion < _questions.length - 1 ? 'Next Question' : 'View Results')
                  : 'Submit Answer',
              onPressed: _showExplanation ? _nextQuestion : _submitAnswer,
              icon: _showExplanation ? Icons.arrow_forward_rounded : Icons.check_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(QuestionModel question, int index) {
    final isSelected = _selectedOption == index;
    final isCorrect = index == question.correctIndex;
    Color bgColor = AppColors.surface;
    Color borderColor = AppColors.border;

    if (_showExplanation) {
      if (isCorrect) {
        bgColor = AppColors.success.withValues(alpha: 0.1);
        borderColor = AppColors.success;
      } else if (isSelected && !isCorrect) {
        bgColor = AppColors.error.withValues(alpha: 0.1);
        borderColor = AppColors.error;
      }
    } else if (isSelected) {
      bgColor = AppColors.primaryMuted;
      borderColor = AppColors.primary;
    }

    return GestureDetector(
      onTap: () => _selectOption(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            // Option letter
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isSelected && !_showExplanation
                    ? AppColors.primary
                    : (_showExplanation && isCorrect
                        ? AppColors.success
                        : AppColors.surfaceLight),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: _showExplanation && isCorrect
                    ? const Icon(Icons.check_rounded, size: 18, color: AppColors.onPrimary)
                    : (_showExplanation && isSelected && !isCorrect
                        ? const Icon(Icons.close_rounded, size: 18, color: AppColors.error)
                        : Text(
                            String.fromCharCode(65 + index), // A, B, C, D
                            style: AppTypography.labelMedium.copyWith(
                              color: isSelected && !_showExplanation
                                  ? AppColors.onPrimary
                                  : AppColors.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          )),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                question.options[index],
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate(
      key: ValueKey('opt_${_currentQuestion}_$index'),
      delay: Duration(milliseconds: 50 * index),
    ).fadeIn(duration: 200.ms).slideX(begin: 0.05, end: 0);
  }

  Color _difficultyColor(QuestionDifficulty d) {
    switch (d) {
      case QuestionDifficulty.easy:
        return AppColors.success;
      case QuestionDifficulty.medium:
        return AppColors.warning;
      case QuestionDifficulty.hard:
        return AppColors.error;
    }
  }

  // ── Phase 2: Results ──
  Widget _buildResults() {
    final pct = (_correctCount / _questions.length * 100).round();
    final result = QuizResultModel(
      subjectId: _selectedSubjectId!,
      totalQuestions: _questions.length,
      correctAnswers: _correctCount,
      easyCorrect: _easyCorrect,
      mediumCorrect: _mediumCorrect,
      hardCorrect: _hardCorrect,
      timeTaken: _stopwatch.elapsed,
      masteryScore: _masteryScore,
    );

    return SingleChildScrollView(
      key: const ValueKey('results'),
      padding: AppSpacing.screenPadding,
      child: Column(
        children: [
          const SizedBox(height: 40),

          // Trophy / result icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Icon(
              pct >= 70 ? Icons.emoji_events_rounded : Icons.school_rounded,
              color: AppColors.onPrimary,
              size: 48,
            ),
          ).animate().scale(
            begin: const Offset(0.3, 0.3),
            end: const Offset(1.0, 1.0),
            duration: 600.ms,
            curve: Curves.elasticOut,
          ),

          const SizedBox(height: 24),

          Text(
            pct >= 70 ? 'Great Job!' : 'Good Effort!',
            style: AppTypography.h1,
          ).animate(delay: 200.ms).fadeIn(duration: 400.ms),

          const SizedBox(height: 8),
          Text(
            'Your diagnostic assessment is complete',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceVariant),
          ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

          const SizedBox(height: 32),

          // Score card
          NexoraCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  '$pct%',
                  style: AppTypography.statNumber.copyWith(fontSize: 48),
                ),
                const SizedBox(height: 4),
                Text('Overall Score', style: AppTypography.caption),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem('${result.correctAnswers}/${result.totalQuestions}', 'Correct'),
                    Container(width: 1, height: 40, color: AppColors.border),
                    _buildStatItem(result.grade, 'Grade'),
                    Container(width: 1, height: 40, color: AppColors.border),
                    _buildStatItem(_formatDuration(result.timeTaken), 'Time'),
                  ],
                ),
              ],
            ),
          ).animate(delay: 400.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 16),

          // Difficulty breakdown
          NexoraCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Difficulty Breakdown', style: AppTypography.h4),
                const SizedBox(height: 16),
                _buildDifficultyBar('Easy', _easyCorrect, 5, AppColors.success),
                const SizedBox(height: 12),
                _buildDifficultyBar('Medium', _mediumCorrect, 5, AppColors.warning),
                const SizedBox(height: 12),
                _buildDifficultyBar('Hard', _hardCorrect, 5, AppColors.error),
              ],
            ),
          ).animate(delay: 500.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 16),

          // Mastery score
          NexoraCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primaryMuted,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      '${(_masteryScore * 100).round()}',
                      style: AppTypography.h3.copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mastery Score', style: AppTypography.h4),
                      const SizedBox(height: 4),
                      Text(
                        'Your personalized learning path has been created based on this score.',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate(delay: 600.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 28),

          // CTA
          NexoraButton(
            label: 'Start Learning',
            onPressed: () {
              Navigator.of(context).pushReplacementNamed(AppRouter.home);
            },
            icon: Icons.rocket_launch_rounded,
          ).animate(delay: 700.ms).fadeIn(duration: 400.ms),

          const SizedBox(height: 12),

          NexoraButton(
            label: 'Retake Quiz',
            variant: NexoraButtonVariant.outlined,
            onPressed: () {
              setState(() {
                _phase = 0;
                _currentQuestion = 0;
                _selectedOption = null;
                _showExplanation = false;
                _correctCount = 0;
                _easyCorrect = 0;
                _mediumCorrect = 0;
                _hardCorrect = 0;
                _consecutiveCorrect = 0;
                _consecutiveWrong = 0;
                _currentDifficulty = QuestionDifficulty.easy;
                _stopwatch.reset();
              });
            },
            icon: Icons.refresh_rounded,
          ).animate(delay: 800.ms).fadeIn(duration: 400.ms),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.h3.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.caption),
      ],
    );
  }

  Widget _buildDifficultyBar(String label, int correct, int total, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(label, style: AppTypography.labelMedium),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total > 0 ? correct / total : 0,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$correct/$total',
          style: AppTypography.labelMedium.copyWith(color: color),
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes;
    final secs = d.inSeconds % 60;
    return '${mins}m ${secs}s';
  }
}
