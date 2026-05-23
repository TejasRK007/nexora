import 'package:flutter/material.dart';
import '../../../core/theme/app_typography.dart';
import '../models/skill_profile_model.dart';

/// Small badge showing proficiency level with color coding.
class ProficiencyBadge extends StatelessWidget {
  final ProficiencyLevel level;
  final bool compact;

  const ProficiencyBadge({super.key, required this.level, this.compact = false});

  Color get _color {
    switch (level) {
      case ProficiencyLevel.beginner:
        return const Color(0xFF66BB6A);
      case ProficiencyLevel.intermediate:
        return const Color(0xFF42A5F5);
      case ProficiencyLevel.advanced:
        return const Color(0xFFAB47BC);
      case ProficiencyLevel.expert:
        return const Color(0xFFEF5350);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _color.withValues(alpha: 0.3)),
      ),
      child: Text(
        compact ? level.label[0].toUpperCase() : level.label,
        style: (compact ? AppTypography.labelSmall : AppTypography.caption).copyWith(
          color: _color,
          fontWeight: FontWeight.w700,
          fontSize: compact ? 9 : 10,
        ),
      ),
    );
  }
}
