import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class AnalyticsBulletSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final List<String> items;

  const AnalyticsBulletSection({
    super.key,
    required this.title,
    required this.icon,
    required this.accent,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(title, style: AppTypography.labelLarge),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text('—', style: AppTypography.caption)
          else
            ...items.asMap().entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(color: accent, height: 1.4)),
                    Expanded(
                      child: Text(
                        e.value,
                        style: AppTypography.bodySmall.copyWith(height: 1.35),
                      ),
                    ),
                  ],
                ),
              )
                  .animate(delay: Duration(milliseconds: 40 * e.key))
                  .fadeIn(duration: 220.ms);
            }),
        ],
      ),
    );
  }
}
