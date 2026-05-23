import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../navigation/app_router.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../shared/widgets/nexora_card.dart';
import 'adaptive/models/adaptive_enrollment_matcher.dart';
import 'adaptive/models/adaptive_topic_catalog.dart';
import 'adaptive/providers/adaptive_progress_provider.dart';
import 'adaptive/widgets/add_quiz_subjects_sheet.dart';

/// Topic-first adaptive hub — topics filtered by enrolled profile subjects by default.
class AdaptiveQuizScreen extends StatefulWidget {
  const AdaptiveQuizScreen({super.key});

  @override
  State<AdaptiveQuizScreen> createState() => _AdaptiveQuizScreenState();
}

class _AdaptiveQuizScreenState extends State<AdaptiveQuizScreen> {
  String _subjectFilter = AdaptiveTopicCatalog.groupedBySubject().keys.first;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid ?? 'anonymous';
      context.read<AdaptiveProgressProvider>().listen(uid);
    });
  }

  /// Signed-in user with no [selectedSubjects] → empty map (prompt to add). Guest → full catalog.
  Map<String, List<AdaptiveTopicEntry>> _visibleGrouped(List<String> enrolled, {required bool isGuest}) {
    final full = AdaptiveTopicCatalog.groupedBySubject();
    if (isGuest) return full;
    if (enrolled.isEmpty) return {};
    final out = <String, List<AdaptiveTopicEntry>>{};
    for (final e in full.entries) {
      final list = e.value.where((t) => AdaptiveEnrollmentMatcher.isTopicVisible(t, enrolled)).toList();
      if (list.isNotEmpty) out[e.key] = list;
    }
    return out;
  }

  Future<void> _openAddSubjects() => showManageQuizSubjectsSheet(context);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUserData;
    final uid = context.watch<AuthProvider>().firebaseUser?.uid;
    final isGuest = uid == null || uid == 'anonymous';
    final enrolled = user?.selectedSubjects ?? [];

    final grouped = _visibleGrouped(enrolled, isGuest: isGuest);
    final subjects = grouped.keys.toList();
    if (subjects.isNotEmpty && !subjects.contains(_subjectFilter)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _subjectFilter = subjects.first);
      });
    }
    final safeFilter = subjects.contains(_subjectFilter) ? _subjectFilter : (subjects.isNotEmpty ? subjects.first : '');
    final topics = grouped[safeFilter] ?? [];

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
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
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Adaptive Challenge', style: AppTypography.h4),
                        Text(
                          isGuest
                              ? 'Browse all topics (sign in to match your enrolled subjects)'
                              : 'Topics match subjects on your profile',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                  Consumer<AdaptiveProgressProvider>(
                    builder: (context, prog, _) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF5E35B1), Color(0xFF311B92)]),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.bolt_rounded, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              '${prog.adaptiveXp} XP',
                              style: AppTypography.labelSmall.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NexoraCard(
                      padding: const EdgeInsets.all(14),
                      child: Consumer<AdaptiveProgressProvider>(
                        builder: (context, prog, _) {
                          return Row(
                            children: [
                              _miniMetric(Icons.local_fire_department_rounded, 'Streak', '${prog.adaptiveStreak}'),
                              const SizedBox(width: 16),
                              _miniMetric(Icons.speed_rounded, 'Pace', prog.learningPace),
                              const SizedBox(width: 16),
                              _miniMetric(
                                Icons.psychology_rounded,
                                'Last confidence',
                                '${(prog.lastSessionConfidence * 100).round()}%',
                              ),
                            ],
                          );
                        },
                      ),
                    ).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'SUBJECT',
                            style: AppTypography.labelSmall.copyWith(letterSpacing: 1.1, color: AppColors.onSurfaceVariant),
                          ),
                        ),
                        if (!isGuest)
                          TextButton.icon(
                            onPressed: _openAddSubjects,
                            icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                            label: Text('Add subjects', style: AppTypography.labelMedium.copyWith(color: AppColors.primary)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (subjects.isEmpty)
                      NexoraCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No enrolled subjects yet',
                              style: AppTypography.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add subject areas you want to practise. You can do that here or from Profile → Quiz subjects.',
                              style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant, height: 1.4),
                            ),
                            const SizedBox(height: 16),
                            NexoraButton(
                              label: 'Add subject areas',
                              icon: Icons.library_add_rounded,
                              onPressed: _openAddSubjects,
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: subjects.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (ctx, i) {
                            final s = subjects[i];
                            final active = s == safeFilter;
                            return GestureDetector(
                              onTap: () => setState(() => _subjectFilter = s),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  color: active ? AppColors.primary : AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: active ? AppColors.primary : AppColors.border),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  s,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: active ? Colors.white : AppColors.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 22),
                    if (subjects.isNotEmpty) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'TOPICS & CONCEPTS',
                              style: AppTypography.labelSmall.copyWith(letterSpacing: 1.1, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                          if (!isGuest)
                            TextButton(
                              onPressed: _openAddSubjects,
                              child: Text('Manage', style: AppTypography.labelSmall.copyWith(color: AppColors.primary)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...topics.asMap().entries.map((e) {
                        final t = e.value;
                        final delay = 80 + e.key * 50;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: NexoraCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.pushNamed(
                                      context,
                                      AppRouter.roadmap,
                                      arguments: {
                                        'topicId': t.id,
                                        'topicTitle': t.topicName,
                                      },
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Icon(t.icon, color: AppColors.primary),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(t.topicName, style: AppTypography.labelLarge),
                                              const SizedBox(height: 4),
                                              Text(
                                                t.concepts.join(' · '),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant, fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(Icons.route_rounded, color: AppColors.primary, size: 22),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Start quiz',
                                  icon: const Icon(Icons.play_circle_fill_rounded, color: AppColors.primary, size: 32),
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    AppRouter.adaptiveQuizSession,
                                    arguments: {'topicId': t.id},
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).animate(delay: Duration(milliseconds: delay)).fadeIn(duration: 320.ms).slideX(begin: 0.04, end: 0);
                      }),
                    ],
                    const SizedBox(height: 28),
                    Text(
                      'Tap a topic for its roadmap; use play to start the adaptive quiz (Easy → Medium → Hard).',
                      style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant, height: 1.4),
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

  Widget _miniMetric(IconData icon, String title, String value) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant, fontSize: 10)),
                Text(value, style: AppTypography.labelMedium.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
