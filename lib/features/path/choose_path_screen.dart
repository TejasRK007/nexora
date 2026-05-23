import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/models/education_level.dart';
import '../../navigation/app_router.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';

/// Choose Your Path Screen — Student selects education level + subjects after sign-up.
/// Options: PU, Engineering, Medical. Subjects are selectable.
class ChoosePathScreen extends StatefulWidget {
  const ChoosePathScreen({super.key});

  @override
  State<ChoosePathScreen> createState() => _ChoosePathScreenState();
}

class _ChoosePathScreenState extends State<ChoosePathScreen> {
  EducationLevel? _selectedLevel;
  final Set<String> _selectedSubjects = {};

  final _paths = const [
    _PathOption(
      level: EducationLevel.pu,
      title: 'Pre-University (PU)',
      subtitle: 'Grades 11–12 • Board & Competitive',
      description: 'Master advanced Science & Commerce subjects for board exams and entrance tests.',
      icon: Icons.science_rounded,
      emoji: '🔬',
      subjects: ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science', 'English Lit.', 'Accountancy', 'Economics', 'Statistics', 'Regional Lang.'],
    ),
    _PathOption(
      level: EducationLevel.engineering,
      title: 'Engineering',
      subtitle: 'B.E / B.Tech • University level',
      description: 'Deep dive into engineering disciplines — from DSA to Theory of Computation.',
      icon: Icons.engineering_rounded,
      emoji: '⚙️',
      subjects: ['DSA', 'Digital Electronics', 'Engg. Math', 'Mechanics', 'DBMS', 'OS', 'Networks', 'OOP', 'Signals', 'Theory of Comp.'],
    ),
    _PathOption(
      level: EducationLevel.medical,
      title: 'Medical',
      subtitle: 'MBBS / BDS • Allied Health Sciences',
      description: 'Comprehensive medical education from Anatomy to Surgery and beyond.',
      icon: Icons.local_hospital_rounded,
      emoji: '🩺',
      subjects: ['Anatomy', 'Physiology', 'Biochemistry', 'Pathology', 'Pharmacology', 'Microbiology', 'Forensic Med.', 'Community Med.', 'Surgery', 'Medicine'],
    ),
  ];

  void _continue() {
    if (_selectedLevel == null || _selectedSubjects.isEmpty) return;
    // Save the selected education level and subjects to Firestore
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null) {
      final dataProvider = context.read<DataProvider>();
      dataProvider.saveEducationLevel(uid, _selectedLevel!.name);
      dataProvider.saveSelectedSubjects(uid, _selectedSubjects.toList());
    }
    Navigator.of(context).pushReplacementNamed(AppRouter.home);
  }

  void _toggleSubject(String subject) {
    setState(() {
      if (_selectedSubjects.contains(subject)) {
        _selectedSubjects.remove(subject);
      } else {
        _selectedSubjects.add(subject);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              // Header
              Center(
                child: Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 20)],
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: AppColors.onPrimary, size: 28),
                ),
              ).animate().scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 500.ms, curve: Curves.elasticOut),
              const SizedBox(height: 20),
              Center(child: Text('Choose Your Path', style: AppTypography.h1).animate(delay: 100.ms).fadeIn(duration: 400.ms)),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Select your education level and the\nsubjects you want to learn.',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.onSurfaceVariant, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ).animate(delay: 200.ms).fadeIn(duration: 400.ms),
              const SizedBox(height: 28),

              // Path options
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: _paths.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, i) => _buildPathCard(_paths[i], i),
                ),
              ),

              const SizedBox(height: 16),

              // Subject count indicator
              if (_selectedLevel != null)
                Center(
                  child: Text(
                    _selectedSubjects.isEmpty
                        ? 'Tap subjects above to select them'
                        : '${_selectedSubjects.length} subject${_selectedSubjects.length == 1 ? '' : 's'} selected',
                    style: AppTypography.labelSmall.copyWith(
                      color: _selectedSubjects.isEmpty ? AppColors.warning : AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 10),

              // Continue as Student button
              NexoraButton(
                label: 'Continue as Student',
                onPressed: (_selectedLevel != null && _selectedSubjects.isNotEmpty) ? _continue : null,
                icon: Icons.arrow_forward_rounded,
              ).animate(delay: 500.ms).fadeIn(duration: 300.ms),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPathCard(_PathOption path, int index) {
    final isSelected = _selectedLevel == path.level;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedLevel = path.level;
          _selectedSubjects.clear();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryMuted : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.15), blurRadius: 16, spreadRadius: 2)]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Icon
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(child: Text(path.emoji, style: const TextStyle(fontSize: 24))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(path.title, style: AppTypography.h4),
                      const SizedBox(height: 2),
                      Text(path.subtitle, style: AppTypography.caption.copyWith(color: AppColors.primary)),
                    ],
                  ),
                ),
                // Selection indicator
                Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded, size: 14, color: AppColors.onPrimary)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(path.description, style: AppTypography.bodySmall.copyWith(height: 1.4)),
            const SizedBox(height: 12),

            // Selectable subject pills
            if (isSelected)
              Text('TAP TO SELECT SUBJECTS', style: AppTypography.labelSmall.copyWith(
                letterSpacing: 0.8, color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.w700)),
            if (isSelected) const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: path.subjects.map((s) {
                final isSubjSelected = isSelected && _selectedSubjects.contains(s);
                return GestureDetector(
                  onTap: isSelected ? () => _toggleSubject(s) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isSubjSelected
                          ? AppColors.primary
                          : isSelected
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSubjSelected
                            ? AppColors.primary
                            : isSelected
                                ? AppColors.primary.withValues(alpha: 0.3)
                                : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSubjSelected) ...[
                          const Icon(Icons.check_rounded, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                        ],
                        Text(s, style: AppTypography.labelSmall.copyWith(
                          color: isSubjSelected
                              ? Colors.white
                              : isSelected
                                  ? AppColors.primary
                                  : AppColors.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: isSubjSelected ? FontWeight.w700 : FontWeight.w500,
                        )),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    ).animate(delay: Duration(milliseconds: 250 + 100 * index)).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0);
  }
}

class _PathOption {
  final EducationLevel level;
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final String emoji;
  final List<String> subjects;

  const _PathOption({
    required this.level,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.emoji,
    required this.subjects,
  });
}
