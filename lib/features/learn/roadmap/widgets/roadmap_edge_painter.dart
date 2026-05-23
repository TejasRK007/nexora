import 'package:flutter/material.dart';

import '../models/roadmap_node_model.dart';

/// Draws curved connectors between roadmap node cards (behind nodes in a [Stack]).
class RoadmapEdgePainter extends CustomPainter {
  RoadmapEdgePainter({
    required this.nodeRectsById,
    required this.edges,
    this.pulse = 1.0,
  });

  final Map<String, Rect> nodeRectsById;
  final List<RoadmapEdgeModel> edges;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8 * (0.85 + 0.15 * pulse)
      ..strokeCap = StrokeCap.round;

    for (final e in edges) {
      final a = nodeRectsById[e.fromId];
      final b = nodeRectsById[e.toId];
      if (a == null || b == null) continue;
      final p0 = Offset(a.center.dx, a.bottom);
      final p3 = Offset(b.center.dx, b.top);
      final midY = (p0.dy + p3.dy) / 2;
      final c1 = Offset(p0.dx, midY);
      final c2 = Offset(p3.dx, midY);
      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p3.dx, p3.dy);

      base.shader = LinearGradient(
        colors: [
          const Color(0xFF5C7CFA).withValues(alpha: 0.15),
          const Color(0xFF7C4DFF).withValues(alpha: 0.55),
          const Color(0xFF00BFA5).withValues(alpha: 0.35),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromPoints(p0, p3));
      canvas.drawPath(path, base);

      final glow = Paint()
        ..color = const Color(0xFF5C7CFA).withValues(alpha: 0.08 * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawPath(path, glow);
    }
  }

  @override
  bool shouldRepaint(covariant RoadmapEdgePainter oldDelegate) {
    return oldDelegate.nodeRectsById != nodeRectsById ||
        oldDelegate.edges != edges ||
        oldDelegate.pulse != pulse;
  }
}

/// Layout metrics for the zoomable roadmap canvas.
class RoadmapCanvasLayout {
  RoadmapCanvasLayout._();

  static const double nodeW = 248;
  static const double nodeH = 112;
  static const double gapY = 44;
  static const double centerX = 280;

  static List<RoadmapNodeModel> sorted(List<RoadmapNodeModel> nodes) {
    final n = [...nodes]..sort((a, b) => a.order.compareTo(b.order));
    return n;
  }

  static Offset topLeftFor(RoadmapNodeModel n, int sortedIndex) {
    final y = 36 + sortedIndex * (nodeH + gapY);
    return Offset(centerX + n.layoutDx - nodeW / 2, y);
  }

  static Rect rectFor(RoadmapNodeModel n, int sortedIndex) {
    final o = topLeftFor(n, sortedIndex);
    return Rect.fromLTWH(o.dx, o.dy, nodeW, nodeH);
  }

  static Size canvasSize(int nodeCount) {
    final h = 36 + nodeCount * (nodeH + gapY) + 80;
    const maxDx = 100.0;
    final w = centerX * 2 + maxDx;
    return Size(w, h.clamp(400.0, 8000.0));
  }
}
