import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../navigation/app_router.dart';
import '../../shared/models/question_model.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../shared/widgets/nexora_card.dart';

/// Quiz Screen — Standalone adaptive quiz accessible from Learn tab.
/// Differs from diagnostic: focuses on a single subject with deeper adaptation.
class QuizScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const QuizScreen({
    super.key,
    this.subjectId = 'math',
    this.subjectName = 'Mathematics',
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<QuestionModel> _questions;
  int _currentIndex = 0;
  int? _selectedOption;
  bool _showExplanation = false;
  int _score = 0;
  bool _quizCompleted = false;
  final Stopwatch _timer = Stopwatch();

  late Future<List<QuestionModel>> _questionsFuture;

  @override
  void initState() {
    super.initState();
    _questionsFuture = context.read<DataProvider>().getQuestionsForSubject(widget.subjectId).then((qs) {
      _questions = qs;
      _timer.start();
      return qs;
    });
  }

  void _selectOption(int index) {
    if (_showExplanation) return;
    setState(() => _selectedOption = index);
  }

  void _submit() {
    if (_selectedOption == null) return;
    setState(() {
      _showExplanation = true;
      if (_selectedOption == _questions[_currentIndex].correctIndex) {
        _score++;
      }
    });
  }

  void _next() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _showExplanation = false;
      });
    } else {
      _timer.stop();
      setState(() => _quizCompleted = true);
      
      final uid = context.read<AuthProvider>().firebaseUser?.uid ?? 'anonymous';
      context.read<DataProvider>().submitQuiz(uid, widget.subjectId, _score, _questions.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_quizCompleted) return _buildResults();

    return FutureBuilder<List<QuestionModel>>(
      future: _questionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.scaffold,
            body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }

        if (_questions.isEmpty) {
          return Scaffold(
            backgroundColor: AppColors.scaffold,
            appBar: AppBar(title: Text(widget.subjectName)),
            body: const Center(child: Text('No questions available.')),
          );
        }

        final q = _questions[_currentIndex];
        final progress = (_currentIndex + 1) / _questions.length;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Header
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(Icons.close_rounded, size: 20, color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRouter.roadmap,
                        arguments: {
                          'subjectId': widget.subjectId,
                          'subjectName': widget.subjectName,
                        },
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.subjectName, style: AppTypography.h4),
                          Text('Question ${_currentIndex + 1} of ${_questions.length}', style: AppTypography.caption),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryMuted,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Score: $_score',
                      style: AppTypography.labelMedium.copyWith(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Progress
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

              // Question
              Text(q.question, style: AppTypography.h2.copyWith(height: 1.4))
                  .animate(key: ValueKey('q_$_currentIndex'))
                  .fadeIn(duration: 300.ms),
              const SizedBox(height: 6),
              Text(
                '${q.topic} • ${q.difficulty.name}',
                style: AppTypography.caption.copyWith(
                  color: q.difficulty == QuestionDifficulty.easy
                      ? AppColors.success
                      : q.difficulty == QuestionDifficulty.medium
                          ? AppColors.warning
                          : AppColors.error,
                ),
              ),
              const SizedBox(height: 22),

              // Options
              Expanded(
                child: ListView.separated(
                  itemCount: q.options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final isSelected = _selectedOption == i;
                    final isCorrect = i == q.correctIndex;
                    Color bg = AppColors.surface;
                    Color border = AppColors.border;

                    if (_showExplanation) {
                      if (isCorrect) {
                        bg = AppColors.success.withValues(alpha: 0.1);
                        border = AppColors.success;
                      } else if (isSelected) {
                        bg = AppColors.error.withValues(alpha: 0.1);
                        border = AppColors.error;
                      }
                    } else if (isSelected) {
                      bg = AppColors.primaryMuted;
                      border = AppColors.primary;
                    }

                    return GestureDetector(
                      onTap: () => _selectOption(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(
                                color: isSelected && !_showExplanation
                                    ? AppColors.primary
                                    : (_showExplanation && isCorrect ? AppColors.success : AppColors.surfaceLight),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: _showExplanation && isCorrect
                                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                                    : (_showExplanation && isSelected && !isCorrect
                                        ? const Icon(Icons.close_rounded, size: 18, color: AppColors.error)
                                        : Text(
                                            String.fromCharCode(65 + i),
                                            style: AppTypography.labelMedium.copyWith(
                                              color: isSelected && !_showExplanation ? AppColors.onPrimary : AppColors.onSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(child: Text(q.options[i], style: AppTypography.bodyMedium)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Explanation
              if (_showExplanation)
                NexoraCard(
                  color: _selectedOption == q.correctIndex
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.error.withValues(alpha: 0.1),
                  border: Border.all(
                    color: _selectedOption == q.correctIndex
                        ? AppColors.success.withValues(alpha: 0.3)
                        : AppColors.error.withValues(alpha: 0.3),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _selectedOption == q.correctIndex ? Icons.check_circle_rounded : Icons.info_rounded,
                        color: _selectedOption == q.correctIndex ? AppColors.success : AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(q.explanation, style: AppTypography.bodySmall.copyWith(color: AppColors.onSurface, height: 1.4))),
                    ],
                  ),
                ).animate().fadeIn(duration: 200.ms),

              const SizedBox(height: 12),

              // Button
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: NexoraButton(
                  label: _showExplanation
                      ? (_currentIndex < _questions.length - 1 ? 'Next' : 'Finish')
                      : 'Submit',
                  onPressed: _showExplanation ? _next : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
      }
    );
  }

  Widget _buildResults() {
    final pct = (_score / _questions.length * 100).round();
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 5)],
                ),
                child: Icon(pct >= 70 ? Icons.emoji_events_rounded : Icons.school_rounded, color: AppColors.onPrimary, size: 48),
              ).animate().scale(begin: const Offset(0.3, 0.3), end: const Offset(1.0, 1.0), duration: 600.ms, curve: Curves.elasticOut),
              const SizedBox(height: 24),
              Text(pct >= 70 ? 'Excellent!' : 'Keep Practicing!', style: AppTypography.h1).animate(delay: 200.ms).fadeIn(duration: 400.ms),
              const SizedBox(height: 8),
              Text('You scored $pct% on ${widget.subjectName}', style: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceVariant)).animate(delay: 300.ms).fadeIn(),
              const SizedBox(height: 32),
              NexoraCard(
                padding: const EdgeInsets.all(24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _stat('$_score/${_questions.length}', 'Correct'),
                    Container(width: 1, height: 40, color: AppColors.border),
                    _stat('${_timer.elapsed.inMinutes}m ${_timer.elapsed.inSeconds % 60}s', 'Time'),
                    Container(width: 1, height: 40, color: AppColors.border),
                    _stat('$pct%', 'Score'),
                  ],
                ),
              ).animate(delay: 400.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
              const SizedBox(height: 28),
              NexoraButton(label: 'Done', onPressed: () => Navigator.pop(context), icon: Icons.check_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Column(
      children: [
        Text(value, style: AppTypography.h3.copyWith(color: AppColors.primary)),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
