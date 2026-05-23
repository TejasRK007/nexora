import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_typography.dart';
import '../models/roadmap_node_model.dart';

class RoadmapNodeTile extends StatelessWidget {
  const RoadmapNodeTile({
    super.key,
    required this.node,
    required this.isRecommended,
    required this.onTap,
  });

  final RoadmapNodeModel node;
  final bool isRecommended;
  final VoidCallback onTap;

  Color _difficultyColor(String d) {
    switch (d.toLowerCase()) {
      case 'easy':
        return const Color(0xFF00C853);
      case 'hard':
        return const Color(0xFFFF5252);
      default:
        return const Color(0xFFFFB74D);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glow = node.completed
        ? const Color(0xFF00BFA5).withValues(alpha: 0.35)
        : isRecommended
            ? const Color(0xFF5C7CFA).withValues(alpha: 0.55)
            : const Color(0xFF5C7CFA).withValues(alpha: 0.22);
    final border = node.completed ? const Color(0xFF00BFA5) : const Color(0xFF5C7CFA);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF12172A).withValues(alpha: 0.92),
            border: Border.all(color: border.withValues(alpha: 0.9), width: node.completed || isRecommended ? 2 : 1.2),
            boxShadow: [
              BoxShadow(color: glow, blurRadius: isRecommended ? 22 : 14, spreadRadius: 0),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (node.completed)
                    const Icon(Icons.check_circle_rounded, color: Color(0xFF00BFA5), size: 18)
                  else if (isRecommended)
                    Icon(Icons.flag_rounded, color: Colors.amber.shade200, size: 18)
                  else
                    Icon(Icons.circle_outlined, color: Colors.white.withValues(alpha: 0.25), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      node.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: _difficultyColor(node.difficulty).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      node.difficulty,
                      style: AppTypography.labelSmall.copyWith(
                        color: _difficultyColor(node.difficulty),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                node.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(color: Colors.white54, height: 1.35, fontSize: 11),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 12, color: Colors.white.withValues(alpha: 0.35)),
                  const SizedBox(width: 4),
                  Text(
                    '${node.estimatedMinutes} min',
                    style: AppTypography.caption.copyWith(color: Colors.white38, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate(key: ValueKey('${node.id}_${node.completed}')).fadeIn(duration: 220.ms).scale(begin: const Offset(0.96, 0.96), curve: Curves.easeOutCubic);
  }
}
