import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/contest_model.dart';
import '../providers/contest_provider.dart';

/// Bottom sheet for creating a new quick contest.
class CreateContestSheet extends StatefulWidget {
  final ContestType? preselectedType;
  const CreateContestSheet({super.key, this.preselectedType});

  @override
  State<CreateContestSheet> createState() => _CreateContestSheetState();
}

class _CreateContestSheetState extends State<CreateContestSheet> {
  late ContestType _selectedType;
  String _selectedCategory = 'Linux';
  String _selectedDifficulty = 'Easy';
  int _questionCount = 10;
  int _secondsPerQ = 30;
  bool _creating = false;

  static const _categories = [
    'Mixed',
    'Linux',
    'Bash',
    'Docker',
    'SQL',
    'Kubernetes',
    'HTML',
    'CSS',
    'JavaScript',
    'PHP',
    'Python',
    'DevOps',
    'Network',
    'Code',
  ];

  @override
  void initState() {
    super.initState();
    _selectedType = widget.preselectedType ?? ContestType.mcqBattle;
    if (_selectedType == ContestType.rapidFire) _secondsPerQ = 10;
    if (_selectedType == ContestType.aptitudeChallenge) {
      _selectedCategory = 'Mixed';
    }
    if (_selectedType == ContestType.aiEnhanced) {
      _selectedCategory = 'Mixed';
    }
  }

  Future<void> _create() async {
    setState(() => _creating = true);
    final uid =
        context.read<AuthProvider>().firebaseUser?.uid ?? 'anonymous';
    final title =
        '${_selectedType.emoji} ${_selectedType.label} · $_selectedCategory';

    final id = await context.read<ContestProvider>().createQuickContest(
          title: title,
          type: _selectedType,
          category: _selectedCategory,
          difficulty: _selectedDifficulty,
          questionCount: _questionCount,
          secondsPerQuestion: _secondsPerQ,
          createdBy: uid,
        );

    if (!mounted) return;
    setState(() => _creating = false);

    if (id != null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('🎉 Contest created! Share the room code.'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to create contest. Try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: ListView(
          controller: ctrl,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Create Contest', style: AppTypography.h2),
            const SizedBox(height: 4),
            Text('Set up your quiz battle', style: AppTypography.caption),
            const SizedBox(height: 24),

            // Contest Type
            _Label('Contest Type'),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ContestType.values.map((t) {
                  final sel = t == _selectedType;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedType = t;
                      if (t == ContestType.rapidFire) _secondsPerQ = 10;
                      if (t == ContestType.aptitudeChallenge ||
                          t == ContestType.aiEnhanced) {
                        _selectedCategory = 'Mixed';
                      }
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.scaffold,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: sel ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Text(
                        '${t.emoji} ${t.label}',
                        style: TextStyle(
                          color: sel ? Colors.white : AppColors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Category
            _Label('Category'),
            const SizedBox(height: 8),
            _DropdownField(
              value: _selectedCategory,
              items: _categories,
              onChanged: (v) => setState(() => _selectedCategory = v),
            ),
            const SizedBox(height: 16),

            // Difficulty
            _Label('Difficulty'),
            const SizedBox(height: 8),
            Row(
              children: ['Easy', 'Medium', 'Hard'].map((d) {
                final sel = d == _selectedDifficulty;
                final color = d == 'Hard'
                    ? AppColors.error
                    : d == 'Medium'
                        ? AppColors.warning
                        : AppColors.success;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedDifficulty = d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel ? color : AppColors.scaffold,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: sel ? color : AppColors.border),
                      ),
                      child: Center(
                        child: Text(d,
                            style: TextStyle(
                              color: sel ? Colors.white : AppColors.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            )),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Questions count
            _Label('Questions: $_questionCount'),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.border,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withValues(alpha: 0.12),
              ),
              child: Slider(
                value: _questionCount.toDouble(),
                min: 5,
                max: 20,
                divisions: 15,
                onChanged: (v) => setState(() => _questionCount = v.round()),
              ),
            ),
            const SizedBox(height: 8),

            // Time per question
            _Label('Seconds per Question: $_secondsPerQ'),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.border,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withValues(alpha: 0.12),
              ),
              child: Slider(
                value: _secondsPerQ.toDouble(),
                min: 10,
                max: 60,
                divisions: 10,
                onChanged: (v) => setState(() => _secondsPerQ = v.round()),
              ),
            ),
            const SizedBox(height: 24),

            // Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  _SummaryRow('Type', '${_selectedType.emoji} ${_selectedType.label}'),
                  _SummaryRow('Category', _selectedCategory),
                  _SummaryRow('Difficulty', _selectedDifficulty),
                  _SummaryRow('Questions', '$_questionCount'),
                  _SummaryRow('Time/Q', '${_secondsPerQ}s'),
                  _SummaryRow('XP Reward', '+${_questionCount * 20} XP'),
                ],
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _creating ? null : _create,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _creating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white))
                    : const Text('Create Contest 🚀',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    ).animate().slideY(begin: 0.2, duration: 350.ms, curve: Curves.easeOut);
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: AppTypography.labelMedium.copyWith(
          color: AppColors.onSurfaceVariant,
          fontSize: 12,
        ),
      );
}

class _DropdownField extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _DropdownField({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.scaffold,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.surface,
          style: AppTypography.bodyMedium,
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) => onChanged(v ?? value),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(label, style: AppTypography.caption),
            const Spacer(),
            Text(value,
                style: AppTypography.labelSmall
                    .copyWith(color: AppColors.primary)),
          ],
        ),
      );
}
