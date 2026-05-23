import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/skill_catalog.dart';

/// Multi-select skill chip grid from the skill catalog.
class SkillChipSelector extends StatelessWidget {
  final List<String> selectedSkills;
  final ValueChanged<String> onToggle;
  final String? filterCategory;

  const SkillChipSelector({
    super.key,
    required this.selectedSkills,
    required this.onToggle,
    this.filterCategory,
  });

  @override
  Widget build(BuildContext context) {
    final skills = filterCategory != null
        ? SkillCatalog.byCategory(filterCategory!)
        : SkillCatalog.skills;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills.map((skill) {
        final isSelected = selectedSkills.contains(skill.name);
        return GestureDetector(
          onTap: () => onToggle(skill.name),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? skill.color.withValues(alpha: 0.15) : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? skill.color : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  skill.icon,
                  size: 16,
                  color: isSelected ? skill.color : AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  skill.name,
                  style: AppTypography.chipText.copyWith(
                    color: isSelected ? skill.color : AppColors.onSurface,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.check_circle, size: 14, color: skill.color),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
