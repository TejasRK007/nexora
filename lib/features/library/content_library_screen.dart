import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/data_provider.dart';
import '../../navigation/app_router.dart';
import '../../shared/models/content_model.dart';
import '../../shared/widgets/nexora_card.dart';

/// Recommended For You Screen — AI-curated content with full navigation.
class ContentLibraryScreen extends StatefulWidget {
  final void Function(int index)? onSwitchTab;

  const ContentLibraryScreen({super.key, this.onSwitchTab});

  @override
  State<ContentLibraryScreen> createState() => _ContentLibraryScreenState();
}

class _ContentLibraryScreenState extends State<ContentLibraryScreen> {
  String _selectedFilter = 'ALL';
  final filters = ['ALL', 'Algebra', 'Physics', 'Quizzes', 'Reading'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                      child: const Center(child: Text('N', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.onPrimary))),
                    ),
                    const SizedBox(width: 12),
                    Text('Nexora', style: AppTypography.h3.copyWith(fontSize: 18)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRouter.notifications),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                        child: const Icon(Icons.notifications_outlined, color: AppColors.onSurface, size: 20),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recommended for You', style: AppTypography.h1).animate().fadeIn(duration: 400.ms),
                    const SizedBox(height: 4),
                    Text('AI-curated content to accelerate your learning.', style: AppTypography.caption),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // AI Tutor Access Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: NexoraCard(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE4EEFF), Color(0xFFD8E8FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.all(16),
                  onTap: () => Navigator.pushNamed(context, AppRouter.tutorChat),
                  child: Row(
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDim],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Nexora AI Tutor', style: AppTypography.labelMedium.copyWith(color: AppColors.primary)),
                            const SizedBox(height: 2),
                            Text(
                              'Stuck? Ask your tutor for a step-by-step breakdown.',
                              style: AppTypography.caption.copyWith(fontSize: 10, height: 1.3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                    ],
                  ),
                ).animate(delay: 100.ms).fadeIn().slideY(begin: 0.05, end: 0),
              ),

              const SizedBox(height: 18),

              // Filter chips
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final isActive = _selectedFilter == filters[i];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedFilter = filters[i]),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: isActive ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: isActive ? AppColors.primary : AppColors.border),
                        ),
                        child: Center(child: Text(filters[i], style: AppTypography.labelMedium.copyWith(
                          color: isActive ? AppColors.onPrimary : AppColors.onSurfaceVariant,
                          fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        ))),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 22),

              // ── Featured AI Pick Card ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: NexoraCard(
                  padding: EdgeInsets.zero,
                  onTap: () => Navigator.pushNamed(context, AppRouter.learning),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image area
                      Container(
                        height: 160,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          gradient: RadialGradient(
                            center: Alignment.center, radius: 0.8,
                            colors: [
                              AppColors.primary.withValues(alpha: 0.2),
                              const Color(0xFFEDF3FF),
                              AppColors.scaffold,
                            ],
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned(top: 30, left: 60,
                              child: Container(width: 100, height: 100,
                                decoration: BoxDecoration(shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5)),
                              ),
                            ),
                            Positioned(top: 50, left: 100,
                              child: Container(width: 60, height: 60,
                                decoration: BoxDecoration(shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1)),
                              ),
                            ),
                            Positioned(top: 20, right: 40,
                              child: Container(width: 40, height: 40,
                                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.15), shape: BoxShape.circle),
                              ),
                            ),
                            Center(
                              child: Container(
                                width: 56, height: 56,
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 16)],
                                ),
                                child: const Icon(Icons.functions_rounded, color: AppColors.onPrimary, size: 28),
                              ),
                            ),
                            Positioned(top: 12, left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(8)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.auto_awesome_rounded, size: 12, color: AppColors.onPrimary),
                                  const SizedBox(width: 4),
                                  Text('AI Pick', style: AppTypography.labelSmall.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w700, fontSize: 10)),
                                ]),
                              ),
                            ),
                            Positioned(top: 12, right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.scaffold.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(8)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.schedule_rounded, size: 12, color: AppColors.onSurface),
                                  const SizedBox(width: 4),
                                  Text('15 min', style: AppTypography.labelSmall.copyWith(fontSize: 10)),
                                ]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Content
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Trending in Algebra', style: AppTypography.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text('Mastering Quadratic Equations', style: AppTypography.h3),
                            const SizedBox(height: 6),
                            Text(
                              'A deep dive into advanced factoring techniques tailored to your recent...',
                              style: AppTypography.bodySmall.copyWith(height: 1.4),
                              maxLines: 2, overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                SizedBox(
                                  width: 56, height: 24,
                                  child: Stack(
                                    children: List.generate(3, (i) => Positioned(
                                      left: i * 16.0,
                                      child: Container(
                                        width: 24, height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: [AppColors.primary, AppColors.warning, AppColors.info][i],
                                          border: Border.all(color: AppColors.surface, width: 2),
                                        ),
                                        child: Center(child: Text(['S', 'A', 'M'][i],
                                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.onPrimary))),
                                      ),
                                    )),
                                  ),
                                ),
                                Text('8.0k', style: AppTypography.caption),
                                const Spacer(),
                                SizedBox(
                                  height: 38,
                                  child: ElevatedButton.icon(
                                    onPressed: () => Navigator.pushNamed(context, AppRouter.learning),
                                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                    label: Text('Start', style: AppTypography.labelMedium.copyWith(color: AppColors.onPrimary)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: AppColors.onPrimary,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 16),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate(delay: 200.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

              const SizedBox(height: 22),

              // ── Quick Cards Row ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildQuickCard(
                      icon: Icons.play_circle_rounded,
                      tag: 'Quick Quiz', tagColor: AppColors.warning,
                      duration: '5 min', title: 'Physics',
                      subtitle: 'Motion Fundamentals',
                      onTap: () => Navigator.pushNamed(context, AppRouter.quiz, arguments: {
                        'subjectId': 'science',
                        'subjectName': 'Physics',
                      }),
                    ),
                    const SizedBox(width: 12),
                    _buildQuickCard(
                      icon: Icons.auto_stories_rounded,
                      tag: 'Reading', tagColor: AppColors.primary,
                      duration: '12 min', title: 'Calculus',
                      subtitle: 'The History of Calculus',
                      onTap: () => Navigator.pushNamed(context, AppRouter.learning),
                    ),
                  ],
                ),
              ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 22),

              // ── Video Lectures Section ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Video Lectures', style: AppTypography.labelLarge),
                    const SizedBox(height: 12),
                    StreamBuilder<List<ContentModel>>(
                      stream: context.read<DataProvider>().getContentStream(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                        }
                        final videos = (snapshot.data ?? [])
                            .where((c) => c.type == ContentType.video)
                            .toList();
                        if (videos.isEmpty) {
                          return Text('No video content available yet.', style: AppTypography.caption);
                        }
                        return Column(
                          children: videos.asMap().entries.map((entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _buildContentRow(entry.value, entry.key),
                          )).toList(),
                        );
                      }
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCard({
    required IconData icon, required String tag, required Color tagColor,
    required String duration, required String title, required String subtitle,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: NexoraCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: tagColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: Text(tag, style: AppTypography.labelSmall.copyWith(color: tagColor, fontSize: 9)),
              ),
              const Spacer(),
              Text(duration, style: AppTypography.labelSmall.copyWith(color: AppColors.primary)),
            ]),
            const SizedBox(height: 10),
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(height: 8),
            Text(title, style: AppTypography.labelMedium),
            Text(subtitle, style: AppTypography.caption.copyWith(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _buildContentRow(ContentModel c, int index) {
    final isQuiz = c.type == ContentType.quiz;
    return NexoraCard(
      padding: const EdgeInsets.all(14),
      onTap: () {
        if (isQuiz) {
          Navigator.pushNamed(context, AppRouter.quiz, arguments: {
            'subjectId': c.subjectId,
            'subjectName': c.topic,
          });
        } else {
          Navigator.pushNamed(context, AppRouter.learning);
        }
      },
      child: Row(
        children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isQuiz ? Icons.quiz_rounded : Icons.play_circle_filled_rounded,
              color: AppColors.primary, size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.title, style: AppTypography.labelMedium),
              const SizedBox(height: 3),
              Text('${c.topic} • ${c.durationMinutes} min', style: AppTypography.caption),
            ],
          )),
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: AppColors.primaryMuted, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.bookmark_outline_rounded, color: AppColors.primary, size: 18),
          ),
        ],
      ),
    ).animate(delay: Duration(milliseconds: 400 + 80 * index)).fadeIn(duration: 300.ms).slideY(begin: 0.03, end: 0);
  }
}
