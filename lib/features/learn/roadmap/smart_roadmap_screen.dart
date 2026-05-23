import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_typography.dart';
import '../../../navigation/app_router.dart';
import '../../../providers/auth_provider.dart';
import 'models/roadmap_node_model.dart';
import 'roadmap_provider.dart';
import 'widgets/roadmap_edge_painter.dart';
import 'widgets/roadmap_node_tile.dart';

/// Immersive roadmap.sh–style flow: zoom/pan canvas, glowing nodes, Firestore progress.
class SmartRoadmapScreen extends StatefulWidget {
  const SmartRoadmapScreen({super.key});

  @override
  State<SmartRoadmapScreen> createState() => _SmartRoadmapScreenState();
}

class _SmartRoadmapScreenState extends State<SmartRoadmapScreen> {
  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  void _bootstrap() {
    if (!mounted) return;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    context.read<RoadmapProvider>().load(args: args, uid: uid);
  }

  void _openNodeSheet(RoadmapNodeModel node) {
    final p = context.read<RoadmapProvider>();
    final next = p.recommendedNext;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E1324),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: MediaQuery.of(ctx).viewPadding.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(node.title, style: AppTypography.h3.copyWith(color: Colors.white)),
              const SizedBox(height: 8),
              Text(node.description, style: AppTypography.bodySmall.copyWith(color: Colors.white70, height: 1.45)),
              const SizedBox(height: 12),
              if (node.subtopics.isNotEmpty) ...[
                Text('Subtopics', style: AppTypography.labelLarge.copyWith(color: Colors.white)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: node.subtopics
                      .map((s) => Chip(
                            label: Text(s, style: const TextStyle(fontSize: 11, color: Colors.white)),
                            backgroundColor: Colors.white.withValues(alpha: 0.08),
                            side: BorderSide.none,
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                'AI explanation (coming soon): personalized breakdowns and drills will plug in here.',
                style: AppTypography.caption.copyWith(color: Colors.amber.shade100, height: 1.4),
              ),
              const SizedBox(height: 12),
              if (next != null)
                Text(
                  next.id == node.id
                      ? 'This is your recommended next focus.'
                      : 'Recommended next: ${next.title}',
                  style: AppTypography.caption.copyWith(color: const Color(0xFF7CFFB2)),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        context.read<RoadmapProvider>().toggleNodeCompleted(node.id);
                        Navigator.pop(ctx);
                      },
                      icon: Icon(node.completed ? Icons.undo_rounded : Icons.check_rounded),
                      label: Text(node.completed ? 'Mark incomplete' : 'Mark complete'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF5C7CFA),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      body: Consumer<RoadmapProvider>(
        builder: (context, p, _) {
          if (p.loading) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF5C7CFA)));
          }
          if (p.loadError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load roadmap.',
                  style: AppTypography.bodyMedium.copyWith(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final sorted = RoadmapCanvasLayout.sorted(p.nodes);
          final rec = p.recommendedNext?.id;
          final rects = <String, Rect>{};
          for (var i = 0; i < sorted.length; i++) {
            rects[sorted[i].id] = RoadmapCanvasLayout.rectFor(sorted[i], i);
          }
          final canvas = RoadmapCanvasLayout.canvasSize(sorted.length);

          return SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 12, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white70),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.resolution?.displayTitle ?? 'Roadmap',
                              style: AppTypography.h4.copyWith(color: Colors.white),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Mastery ${(p.masteryProgress * 100).round()}% · ${sorted.length} milestones',
                              style: AppTypography.caption.copyWith(color: Colors.white38),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: InteractiveViewer(
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(160),
                    minScale: 0.35,
                    maxScale: 2.8,
                    child: RepaintBoundary(
                      child: SizedBox(
                        width: canvas.width,
                        height: canvas.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: RoadmapEdgePainter(
                                  nodeRectsById: rects,
                                  edges: p.edges,
                                  pulse: 1,
                                ),
                              ),
                            ),
                            ...List.generate(sorted.length, (i) {
                              final n = sorted[i];
                              final r = rects[n.id]!;
                              return Positioned(
                                left: r.left,
                                top: r.top,
                                width: RoadmapCanvasLayout.nodeW,
                                height: RoadmapCanvasLayout.nodeH,
                                child: RoadmapNodeTile(
                                  node: n,
                                  isRecommended: rec == n.id,
                                  onTap: () => _openNodeSheet(n),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (p.resolution?.adaptiveTopicId != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          AppRouter.adaptiveQuizSession,
                          arguments: {'topicId': p.resolution!.adaptiveTopicId},
                        );
                      },
                      icon: const Icon(Icons.bolt_rounded),
                      label: const Text('Open Adaptive Challenge'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF5E35B1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
