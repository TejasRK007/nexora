import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/performance_summary_model.dart';

/// Simple weekday activity strip (Mon–Sun) from [PerformanceSummary.weekdayActivity].
class AnalyticsWeekdayHeatmap extends StatelessWidget {
  final PerformanceSummary summary;

  const AnalyticsWeekdayHeatmap({super.key, required this.summary});

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final raw = summary.weekdayActivity;
    if (raw.length < 7) {
      return Text(
        'Study rhythm will appear once weekly activity is recorded.',
        style: AppTypography.caption,
      );
    }
    final maxV = raw.reduce((a, b) => a > b ? a : b).clamp(1, 999);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Study rhythm (hours-shaped)', style: AppTypography.labelSmall),
        const SizedBox(height: 10),
        Row(
          children: List.generate(7, (i) {
            final v = raw[i].clamp(0, 24);
            final t = v / maxV;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  children: [
                    Container(
                      height: 56,
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: 8 + (40 * t),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary.withValues(alpha: 0.25 + 0.55 * t),
                              AppColors.primary.withValues(alpha: 0.5 + 0.35 * t),
                            ],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _labels[i],
                      style: AppTypography.caption.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
