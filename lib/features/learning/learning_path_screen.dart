import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/nexora_button.dart';

/// Learning Path Screen — Timeline/roadmap with connected nodes.
/// Shows completed, in-progress, and locked units.
class LearningPathScreen extends StatelessWidget {
  const LearningPathScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Text('N', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.onPrimary))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Learning Journey', style: AppTypography.h4),
                      Text('Mastering Advanced Algorithms', style: AppTypography.caption),
                    ],
                  )),
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                    child: const Icon(Icons.search_rounded, size: 18, color: AppColors.onSurface),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                    child: const Icon(Icons.notifications_outlined, size: 18, color: AppColors.onSurface),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Learning Path subtitle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.route_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Text('Learning Path', style: AppTypography.h2),
                ],
              ),
            ),

            const SizedBox(height: 4),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    alignment: Alignment.center,
                    child: const SizedBox(),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(8)),
                          child: Row(children: [
                            Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                            const SizedBox(width: 4),
                            Text('Current', style: AppTypography.labelSmall.copyWith(fontSize: 9)),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        Text('Estimated time: 2h 15m', style: AppTypography.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Timeline
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _buildTimelineNode(
                    status: _NodeStatus.completed,
                    unitNumber: 1,
                    title: 'Big O Notation',
                    subtitle: 'Completed on Sep 10',
                    isFirst: true,
                  ),
                  _buildTimelineNode(
                    status: _NodeStatus.completed,
                    unitNumber: 2,
                    title: 'Sorting Algorithms',
                    subtitle: 'Completed on Sep 12',
                  ),
                  _buildTimelineNode(
                    status: _NodeStatus.inProgress,
                    unitNumber: 3,
                    title: 'Graph Theory Basics',
                    subtitle: 'IN PROGRESS',
                    topics: ['Introduction to Graphs (70%)', 'Adjacency Matrices (Read)'],
                    isExpanded: true,
                  ),
                  _buildTimelineNode(
                    status: _NodeStatus.locked,
                    unitNumber: 4,
                    title: 'Dynamic Programming',
                    subtitle: 'Locked',
                  ),
                  _buildTimelineNode(
                    status: _NodeStatus.locked,
                    unitNumber: 5,
                    title: 'Greedy Algorithms',
                    subtitle: 'Locked',
                    isLast: true,
                  ),
                  const SizedBox(height: 16),
                  NexoraButton(
                    label: 'Start Next Unit',
                    onPressed: () {},
                    icon: Icons.arrow_forward_rounded,
                  ).animate(delay: 600.ms).fadeIn(duration: 300.ms),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineNode({
    required _NodeStatus status,
    required int unitNumber,
    required String title,
    required String subtitle,
    List<String>? topics,
    bool isExpanded = false,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final isCompleted = status == _NodeStatus.completed;
    final isActive = status == _NodeStatus.inProgress;
    final isLocked = status == _NodeStatus.locked;

    final Color nodeColor = isCompleted
        ? AppColors.primary
        : isActive
            ? AppColors.primary
            : AppColors.surfaceVariant;

    final Color lineColor = isCompleted
        ? AppColors.primary.withValues(alpha: 0.5)
        : AppColors.surfaceVariant;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline column
          SizedBox(
            width: 28,
            child: Column(
              children: [
                // Node circle
                Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    color: nodeColor,
                    shape: BoxShape.circle,
                    border: isActive ? Border.all(color: AppColors.primary, width: 3) : null,
                    boxShadow: isActive
                        ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 10, spreadRadius: 2)]
                        : null,
                  ),
                  child: isCompleted
                      ? const Icon(Icons.check_rounded, size: 14, color: AppColors.onPrimary)
                      : isActive
                          ? Container(width: 8, height: 8, decoration: BoxDecoration(
                              color: AppColors.onPrimary, shape: BoxShape.circle,
                            ))
                          : const Icon(Icons.lock_rounded, size: 10, color: AppColors.onSurfaceDim),
                ),
                // Connector line
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: lineColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Unit badge
                  Row(
                    children: [
                      Text(
                        'Unit $unitNumber',
                        style: AppTypography.labelSmall.copyWith(
                          color: isLocked ? AppColors.onSurfaceDim : AppColors.onSurfaceVariant,
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('IN PROGRESS', style: AppTypography.labelSmall.copyWith(
                            color: AppColors.onPrimary, fontSize: 9, fontWeight: FontWeight.w700,
                          )),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Title
                  Text(
                    title,
                    style: AppTypography.h4.copyWith(
                      color: isLocked ? AppColors.onSurfaceDim : AppColors.onSurface,
                    ),
                  ),

                  if (!isExpanded)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle,
                        style: AppTypography.caption.copyWith(
                          color: isLocked ? AppColors.onSurfaceDim.withValues(alpha: 0.6) : null,
                        ),
                      ),
                    ),

                  // Expanded topics for in-progress unit
                  if (isExpanded && topics != null) ...[
                    const SizedBox(height: 10),
                    ...topics.map((topic) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 6, height: 6,
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(topic, style: AppTypography.bodySmall)),
                        ],
                      ),
                    )),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ).animate(delay: Duration(milliseconds: 100 * unitNumber)).fadeIn(duration: 300.ms).slideX(begin: 0.05, end: 0);
  }
}

enum _NodeStatus { completed, inProgress, locked }
