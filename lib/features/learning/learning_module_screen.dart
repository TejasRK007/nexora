import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../navigation/app_router.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../shared/widgets/nexora_chip.dart';

/// Learning Module Screen — Content viewer with chapter sections.
class LearningModuleScreen extends StatefulWidget {
  const LearningModuleScreen({super.key});

  @override
  State<LearningModuleScreen> createState() => _LearningModuleScreenState();
}

class _LearningModuleScreenState extends State<LearningModuleScreen> {
  int _selectedChapter = 0;
  bool _isBookmarked = false;

  final List<_Chapter> _chapters = const [
    _Chapter(
      title: 'Introduction to Algebra',
      duration: '5 min read',
      content: 'Algebra is a branch of mathematics that uses symbols (usually letters) to represent unknown values in equations and expressions.\n\nAt its core, algebra is about finding the unknown. When you see an equation like x + 5 = 12, algebra gives you the tools to determine that x = 7.\n\nKey Concepts:\n• Variables — Letters that represent unknown values\n• Constants — Fixed numerical values\n• Expressions — Combinations of variables and constants\n• Equations — Statements that two expressions are equal\n\nAlgebra forms the foundation for virtually all advanced mathematics, from calculus to statistics.',
      isCompleted: true,
    ),
    _Chapter(
      title: 'Variables & Expressions',
      duration: '8 min read',
      content: 'A variable is a symbol, usually a letter, that represents a number we don\'t know yet. The most common variables are x, y, and z.\n\nAn algebraic expression combines variables, numbers, and operations:\n• 3x + 2 — a linear expression\n• x² + 5x - 3 — a quadratic expression\n• 2(x + 4) — an expression with grouping\n\nSimplifying Expressions:\n1. Combine like terms: 3x + 2x = 5x\n2. Distribute: 2(x + 3) = 2x + 6\n3. Factor: x² + 5x = x(x + 5)\n\nPractice identifying parts of expressions to build your algebraic fluency.',
      isCompleted: true,
    ),
    _Chapter(
      title: 'Solving Linear Equations',
      duration: '10 min read',
      content: 'A linear equation is an equation where the highest power of the variable is 1.\n\nSolving Steps:\n1. Simplify each side separately\n2. Move variable terms to one side\n3. Move constant terms to the other side\n4. Divide both sides by the coefficient\n\nExample: Solve 3x + 7 = 22\nStep 1: Subtract 7 from both sides → 3x = 15\nStep 2: Divide both sides by 3 → x = 5\nStep 3: Check: 3(5) + 7 = 15 + 7 = 22 ✓\n\nGolden Rule: Whatever you do to one side, you must do to the other.',
      isCompleted: false,
    ),
    _Chapter(
      title: 'Word Problems',
      duration: '12 min read',
      content: 'Translating word problems into algebra is a crucial skill.\n\nCommon translations:\n• "is" → =\n• "more than" → +\n• "less than" → −\n• "times" → ×\n• "divided by" → ÷\n\nExample: "A number increased by 7 equals 15"\nTranslation: x + 7 = 15\nSolution: x = 8\n\nStrategy for word problems:\n1. Read the problem carefully\n2. Identify what\'s unknown (your variable)\n3. Write the equation\n4. Solve and check your answer\n5. Make sure the answer makes sense in context.',
      isCompleted: false,
    ),
    _Chapter(
      title: 'Practice & Review',
      duration: '15 min quiz',
      content: 'Time to test your understanding with a comprehensive review.\n\nThis chapter includes:\n• 10 practice problems covering all topics\n• Step-by-step solution breakdowns\n• Common mistake analysis\n• Tips for exam preparation\n\nRemember:\n• Show all your working\n• Check answers by substitution\n• Look for patterns in problems\n• Don\'t rush — accuracy matters more than speed',
      isCompleted: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final chapter = _chapters[_selectedChapter];

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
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
                      child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRouter.roadmap,
                        arguments: {
                          'topicTitle': 'Algebra Fundamentals',
                          'subjectName': 'Mathematics',
                        },
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Algebra Fundamentals', style: AppTypography.h4),
                          Text('Mathematics • 5 chapters', style: AppTypography.caption),
                        ],
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _isBookmarked = !_isBookmarked),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: _isBookmarked ? AppColors.primaryMuted : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _isBookmarked ? AppColors.primary : AppColors.border),
                      ),
                      child: Icon(
                        _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                        size: 20,
                        color: _isBookmarked ? AppColors.primary : AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Progress Bar ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Progress', style: AppTypography.labelSmall),
                      Text(
                        '${_chapters.where((c) => c.isCompleted).length}/${_chapters.length} completed',
                        style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _chapters.where((c) => c.isCompleted).length / _chapters.length,
                      backgroundColor: AppColors.surfaceVariant,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Chapter Tabs ──
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _chapters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final ch = _chapters[index];
                  final isActive = _selectedChapter == index;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedChapter = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isActive ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          if (ch.isCompleted)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: isActive ? AppColors.onPrimary : AppColors.success,
                              ),
                            ),
                          Center(
                            child: Text(
                              'Ch ${index + 1}',
                              style: AppTypography.labelMedium.copyWith(
                                color: isActive ? AppColors.onPrimary : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // ── Content ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Chapter header
                    Row(
                      children: [
                        Expanded(
                          child: Text(chapter.title, style: AppTypography.h2),
                        ),
                        NexoraChip(
                          label: chapter.duration,
                          icon: Icons.schedule_rounded,
                          iconColor: AppColors.primary,
                        ),
                      ],
                    ).animate(key: ValueKey('ch_$_selectedChapter')).fadeIn(duration: 300.ms),

                    const SizedBox(height: 20),

                    // Content body
                    Text(
                      chapter.content,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.onSurface.withValues(alpha: 0.9),
                        height: 1.7,
                      ),
                    ).animate(key: ValueKey('content_$_selectedChapter'), delay: 100.ms).fadeIn(duration: 300.ms),

                    const SizedBox(height: 24),

                    // Action buttons
                    if (!chapter.isCompleted) ...[
                      NexoraButton(
                        label: 'Mark as Complete',
                        onPressed: () {
                          // Dummy — just show feedback
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Chapter marked as complete!', style: AppTypography.bodyMedium),
                              backgroundColor: AppColors.surface,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        },
                        icon: Icons.check_circle_rounded,
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (_selectedChapter < _chapters.length - 1)
                      NexoraButton(
                        label: 'Next Chapter',
                        variant: NexoraButtonVariant.outlined,
                        onPressed: () {
                          setState(() => _selectedChapter++);
                        },
                        icon: Icons.arrow_forward_rounded,
                      ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chapter {
  final String title;
  final String duration;
  final String content;
  final bool isCompleted;

  const _Chapter({
    required this.title,
    required this.duration,
    required this.content,
    required this.isCompleted,
  });
}
