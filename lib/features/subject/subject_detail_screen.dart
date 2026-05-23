import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/data_provider.dart';
import 'package:provider/provider.dart';
import '../../navigation/app_router.dart';
import '../../shared/models/subject_model.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../shared/widgets/nexora_card.dart';

/// Subject Detail Screen — mastery ring, chapter list, Start Quiz / Start Learning.
/// Receives a SubjectModel via route arguments: { 'subject': SubjectModel }
class SubjectDetailScreen extends StatefulWidget {
  final SubjectModel subject;

  const SubjectDetailScreen({super.key, required this.subject});

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {

  static const Map<String, IconData> _iconMap = {
    'calculate': Icons.calculate_rounded,
    'science': Icons.science_rounded,
    'menu_book': Icons.menu_book_rounded,
    'history_edu': Icons.history_edu_rounded,
    'computer': Icons.computer_rounded,
  };

  late Future<List<Map<String, dynamic>>> _chaptersFuture;

  @override
  void initState() {
    super.initState();
    _chaptersFuture = context.read<DataProvider>().getChaptersForSubject(widget.subject.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.subject;
    final subjectIcon = _iconMap[s.icon] ?? Icons.book_rounded;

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
                    child: Text(s.name, style: AppTypography.h4),
                  ),
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.bookmark_outline_rounded, size: 20, color: AppColors.onSurface),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms),

            // ── Scrollable body ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Hero card: mastery ring + stats ──
                    NexoraCard(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEBF0FF), Color(0xFFE4ECFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                      padding: const EdgeInsets.all(22),
                      child: Row(
                        children: [
                          // Mastery ring
                          CircularPercentIndicator(
                            radius: 52,
                            lineWidth: 8,
                            percent: s.masteryScore,
                            animation: true,
                            animationDuration: 1200,
                            circularStrokeCap: CircularStrokeCap.round,
                            progressColor: AppColors.primary,
                            backgroundColor: AppColors.surfaceVariant,
                            center: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(subjectIcon, color: AppColors.primary, size: 22),
                                const SizedBox(height: 2),
                                Text(
                                  '${(s.masteryScore * 100).round()}%',
                                  style: AppTypography.labelMedium.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 22),
                          // Stats
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name, style: AppTypography.h4),
                                const SizedBox(height: 4),
                                Text('Mastery Score', style: AppTypography.caption),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    _statPill(Icons.menu_book_rounded,
                                        '${s.completedLessons}/${s.totalLessons}', 'Lessons'),
                                    const SizedBox(width: 10),
                                    _statPill(Icons.timer_rounded,
                                        '${(s.studyMinutes / 60).toStringAsFixed(1)}h', 'Studied'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ).animate(delay: 100.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

                    const SizedBox(height: 20),

                    // ── Action buttons ──
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRouter.quiz,
                                arguments: {
                                  'subjectId': s.id,
                                  'subjectName': s.name,
                                },
                              ),
                              icon: const Icon(Icons.quiz_rounded, size: 18),
                              label: Text('Start Quiz',
                                  style: AppTypography.labelMedium.copyWith(color: AppColors.onPrimary)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.pushNamed(context, AppRouter.learning),
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: Text('Start Learning',
                                  style: AppTypography.labelMedium.copyWith(color: AppColors.primary)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ).animate(delay: 200.ms).fadeIn(duration: 350.ms),

                    const SizedBox(height: 24),

                    // ── Chapters section ──
                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: _chaptersFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        
                        final chapters = snapshot.data ?? [];
                        final completedChapters = chapters.where((c) => c['isCompleted'] == true).length;

                        return Column(
                          children: [
                            Row(
                              children: [
                                Text('Chapters', style: AppTypography.labelLarge),
                                const Spacer(),
                                Text(
                                  '$completedChapters/${chapters.length} done',
                                  style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Overall progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: chapters.isEmpty ? 0 : completedChapters / chapters.length,
                                backgroundColor: AppColors.surfaceVariant,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                                minHeight: 6,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Chapter list
                            if (chapters.isEmpty)
                              Text('No chapters available.', style: AppTypography.caption)
                            else
                              ...chapters.asMap().entries.map((entry) {
                                final i = entry.key;
                                final ch = entry.value;
                                return _buildChapterTile(ch, i);
                              }),
                          ],
                        );
                      }
                    ),

                    const SizedBox(height: 24),

                    // ── Learning Path button ──
                    NexoraButton(
                      label: 'View Learning Path',
                      variant: NexoraButtonVariant.outlined,
                      icon: Icons.route_rounded,
                      onPressed: () => Navigator.pushNamed(context, AppRouter.learningPath),
                    ).animate(delay: 500.ms).fadeIn(duration: 300.ms),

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

  Widget _statPill(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: AppTypography.labelMedium.copyWith(fontSize: 11)),
              Text(label, style: AppTypography.labelSmall.copyWith(fontSize: 9, color: AppColors.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChapterTile(Map<String, dynamic> ch, int index) {
    final isCompleted = ch['isCompleted'] as bool;
    final progress = (ch['progress'] as num).toDouble();
    final isInProgress = !isCompleted && progress > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(
          context,
          AppRouter.roadmap,
          arguments: {
            'topicTitle': (ch['title'] as String?) ?? 'Chapter',
            'subjectId': widget.subject.id,
            'subjectName': widget.subject.name,
          },
        ),
        child: NexoraCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Status icon
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.success.withValues(alpha: 0.15)
                      : isInProgress
                          ? AppColors.primaryMuted
                          : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.success.withValues(alpha: 0.4)
                        : isInProgress
                            ? AppColors.primary.withValues(alpha: 0.4)
                            : AppColors.border,
                  ),
                ),
                child: Icon(
                  isCompleted
                      ? Icons.check_rounded
                      : isInProgress
                          ? Icons.play_arrow_rounded
                          : Icons.lock_outline_rounded,
                  size: 18,
                  color: isCompleted
                      ? AppColors.success
                      : isInProgress
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 14),

              // Chapter info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ch['title'] as String,
                            style: AppTypography.labelMedium.copyWith(
                              color: isCompleted
                                  ? AppColors.onSurface
                                  : isInProgress
                                      ? AppColors.onSurface
                                      : AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (isInProgress)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${(progress * 100).round()}%',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.onPrimary,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 11, color: AppColors.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(ch['duration'] as String, style: AppTypography.caption.copyWith(fontSize: 11)),
                        if (isCompleted) ...[
                          const SizedBox(width: 8),
                          Text('Completed', style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.success)),
                        ],
                      ],
                    ),
                    if (isInProgress) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: AppColors.surfaceVariant,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                          minHeight: 4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    ).animate(delay: Duration(milliseconds: 300 + 60 * index)).fadeIn(duration: 280.ms).slideX(begin: 0.04, end: 0);
  }
}
