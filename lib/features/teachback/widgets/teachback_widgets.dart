import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Animated waveform visualizer shown during recording.
/// Uses a row of animated bars that pulse with different frequencies.
class WaveformWidget extends StatefulWidget {
  final bool isActive;
  final Color? color;
  final int barCount;
  final double height;

  const WaveformWidget({
    super.key,
    required this.isActive,
    this.color,
    this.barCount = 30,
    this.height = 48,
  });

  @override
  State<WaveformWidget> createState() => _WaveformWidgetState();
}

class _WaveformWidgetState extends State<WaveformWidget>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;
  final _random = Random();

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.barCount, (i) {
      final duration = 400 + _random.nextInt(600);
      return AnimationController(
        vsync: this,
        duration: Duration(milliseconds: duration),
      );
    });

    _animations = _controllers.map((ctrl) {
      return Tween<double>(begin: 0.15, end: 1.0).animate(
        CurvedAnimation(parent: ctrl, curve: Curves.easeInOut),
      );
    }).toList();

    if (widget.isActive) _startAll();
  }

  void _startAll() {
    for (var i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 20), () {
        if (mounted && widget.isActive) {
          _controllers[i].repeat(reverse: true);
        }
      });
    }
  }

  void _stopAll() {
    for (final ctrl in _controllers) {
      ctrl.animateTo(0.15, duration: const Duration(milliseconds: 300));
    }
  }

  @override
  void didUpdateWidget(WaveformWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _startAll();
      } else {
        _stopAll();
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barColor = widget.color ?? AppColors.primary;
    return SizedBox(
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(widget.barCount, (i) {
          return AnimatedBuilder(
            animation: _animations[i],
            builder: (_, __) {
              return Container(
                width: 3,
                height: widget.height * _animations[i].value,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: barColor.withValues(
                    alpha: 0.4 + 0.6 * _animations[i].value,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

/// Circular mic button with animated pulse ring when recording.
class RecordButton extends StatelessWidget {
  final bool isRecording;
  final bool isPaused;
  final VoidCallback onTap;
  final double size;

  const RecordButton({
    super.key,
    required this.isRecording,
    required this.isPaused,
    required this.onTap,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final color = isRecording && !isPaused
        ? const Color(0xFFE53935)
        : AppColors.primary;

    Widget button = GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 20,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Icon(
          isRecording
              ? (isPaused ? Icons.play_arrow_rounded : Icons.stop_rounded)
              : Icons.mic_rounded,
          color: Colors.white,
          size: size * 0.42,
        ),
      ),
    );

    // Pulse ring animation when actively recording
    if (isRecording && !isPaused) {
      button = Stack(
        alignment: Alignment.center,
        children: [
          // Outer pulse
          Container(
            width: size + 20,
            height: size + 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
            ),
          )
              .animate(onPlay: (c) => c.repeat())
              .scaleXY(begin: 0.85, end: 1.15, duration: 900.ms)
              .fadeOut(duration: 600.ms),
          button,
        ],
      );
    }

    return button;
  }
}

/// Score ring widget — circular progress with centered label.
class ScoreRing extends StatelessWidget {
  final int score;
  final String label;
  final Color color;
  final double size;

  const ScoreRing({
    super.key,
    required this.score,
    required this.label,
    required this.color,
    this.size = 90,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$score',
                    style: AppTypography.h3.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '/100',
                    style: AppTypography.caption.copyWith(
                      color: color.withValues(alpha: 0.7),
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Animated progress bar for scores / concept coverage.
class AnimatedProgressBar extends StatelessWidget {
  final String label;
  final double value; // 0.0 – 1.0
  final Color color;

  const AnimatedProgressBar({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.labelSmall),
            Text(
              '${(value * 100).round()}%',
              style: AppTypography.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}

/// Mastery badge pill.
class MasteryBadge extends StatelessWidget {
  final String masteryLevel;

  const MasteryBadge({super.key, required this.masteryLevel});

  static const _colors = {
    'beginner': Color(0xFF8BC34A),
    'developing': Color(0xFFFF9800),
    'intermediate': Color(0xFF2196F3),
    'advanced': Color(0xFF9C27B0),
    'expert': Color(0xFFFFD700),
  };

  @override
  Widget build(BuildContext context) {
    final key = masteryLevel.toLowerCase();
    final color = _colors[key] ?? AppColors.primary;
    final emoji = switch (key) {
      'beginner' => '🌱',
      'developing' => '🔥',
      'intermediate' => '⚡',
      'advanced' => '🚀',
      'expert' => '🏆',
      _ => '📚',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Text(
            masteryLevel,
            style: AppTypography.labelMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Expandable list section (strengths / weaknesses / missing concepts).
class TeachBackSection extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;
  final bool startExpanded;

  const TeachBackSection({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
    this.startExpanded = false,
  });

  @override
  State<TeachBackSection> createState() => _TeachBackSectionState();
}

class _TeachBackSectionState extends State<TeachBackSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.startExpanded;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(widget.icon, color: widget.color, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${widget.title} (${widget.items.length})',
                      style: AppTypography.labelLarge.copyWith(
                        color: widget.color,
                      ),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: widget.color,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widget.items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 6, right: 10),
                              decoration: BoxDecoration(
                                color: widget.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                item,
                                style: AppTypography.bodySmall.copyWith(
                                  height: 1.5,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
