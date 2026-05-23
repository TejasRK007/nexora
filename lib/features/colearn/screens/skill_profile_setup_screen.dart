import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/skill_profile_model.dart';
import '../models/skill_catalog.dart';
import '../providers/skill_provider.dart';
import '../widgets/skill_chip_selector.dart';


/// Multi-step skill profile setup / edit screen.
class SkillProfileSetupScreen extends StatefulWidget {
  const SkillProfileSetupScreen({super.key});

  @override
  State<SkillProfileSetupScreen> createState() => _SkillProfileSetupScreenState();
}

class _SkillProfileSetupScreenState extends State<SkillProfileSetupScreen> {
  final _pageController = PageController();
  int _currentStep = 0;
  static const _totalSteps = 4;

  // Form state
  List<String> _knownSkills = [];
  List<String> _learningSkills = [];
  Map<String, ProficiencyLevel> _proficiencies = {};
  Map<String, bool> _availability = {
    'mon': false, 'tue': false, 'wed': false,
    'thu': false, 'fri': false, 'sat': false, 'sun': false,
  };
  final _bioController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Pre-fill from existing profile if editing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final existing = context.read<SkillProvider>().profile;
      if (existing != null) {
        setState(() {
          _knownSkills = existing.knownSkillNames;
          _learningSkills = existing.learningSkillNames;
          _proficiencies = {
            for (final s in existing.knownSkills) s.skillName: s.proficiency,
            for (final s in existing.learningSkills) s.skillName: s.proficiency,
          };
          _availability = Map.from(existing.availability);
          _bioController.text = existing.bio;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(duration: 300.ms, curve: Curves.easeInOut);
      setState(() => _currentStep++);
    } else {
      _saveProfile();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(duration: 300.ms, curve: Curves.easeInOut);
      setState(() => _currentStep--);
    }
  }

  Future<void> _saveProfile() async {
    final user = context.read<AuthProvider>().currentUserData;
    if (user == null) return;

    final profile = SkillProfileModel(
      uid: user.uid,
      displayName: user.name,
      knownSkills: _knownSkills.map((s) => SkillEntry(
        skillName: s,
        proficiency: _proficiencies[s] ?? ProficiencyLevel.beginner,
      )).toList(),
      learningSkills: _learningSkills.map((s) => SkillEntry(
        skillName: s,
        proficiency: _proficiencies[s] ?? ProficiencyLevel.beginner,
      )).toList(),
      availability: _availability,
      bio: _bioController.text.trim(),
      profileImageUrl: user.avatarUrl,
      xp: user.xp,
      streak: user.streakDays,
    );

    await context.read<SkillProvider>().saveProfile(profile);

    if (mounted) {
      Navigator.pop(context);
    }
  }

  bool get _canContinue {
    switch (_currentStep) {
      case 0: return _knownSkills.isNotEmpty;
      case 1: return _learningSkills.isNotEmpty;
      case 2: return _availability.values.any((v) => v);
      case 3: return true;
      default: return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<SkillProvider>().isLoading;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        title: Text('Skill Profile', style: AppTypography.h3),
        leading: _currentStep > 0
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _prevStep)
            : IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(
        children: [
          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: List.generate(_totalSteps, (i) {
                final isCurrent = i == _currentStep;
                final isDone = i < _currentStep;
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: isDone || isCurrent ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Step ${_currentStep + 1} of $_totalSteps',
              style: AppTypography.caption,
            ),
          ),
          const SizedBox(height: 16),
          // Pages
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildKnownSkillsStep(),
                _buildLearningSkillsStep(),
                _buildAvailabilityStep(),
                _buildBioStep(),
              ],
            ),
          ),
          // Bottom button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _canContinue && !isLoading ? _nextStep : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  disabledBackgroundColor: AppColors.border,
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : Text(
                        _currentStep == _totalSteps - 1 ? 'Save Profile' : 'Continue',
                        style: AppTypography.buttonText,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKnownSkillsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Skills You Know 💪', style: AppTypography.h2),
          const SizedBox(height: 4),
          Text('Select skills you can teach others', style: AppTypography.caption),
          const SizedBox(height: 20),
          // Category tabs
          for (final cat in SkillCatalog.categories) ...[
            Text(cat, style: AppTypography.labelLarge.copyWith(color: AppColors.primary)),
            const SizedBox(height: 8),
            SkillChipSelector(
              selectedSkills: _knownSkills,
              filterCategory: cat,
              onToggle: (skill) => setState(() {
                if (_knownSkills.contains(skill)) {
                  _knownSkills.remove(skill);
                } else {
                  _knownSkills.add(skill);
                  // Remove from learning if already there
                  _learningSkills.remove(skill);
                }
              }),
            ),
            const SizedBox(height: 16),
          ],
          // Proficiency setting for selected skills
          if (_knownSkills.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Set Proficiency', style: AppTypography.h4),
            const SizedBox(height: 8),
            ..._knownSkills.map((skill) => _proficiencyRow(skill)),
          ],
          const SizedBox(height: 60),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildLearningSkillsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Skills to Learn 📚', style: AppTypography.h2),
          const SizedBox(height: 4),
          Text('Select skills you want to learn from peers', style: AppTypography.caption),
          const SizedBox(height: 20),
          for (final cat in SkillCatalog.categories) ...[
            Text(cat, style: AppTypography.labelLarge.copyWith(color: AppColors.warning)),
            const SizedBox(height: 8),
            SkillChipSelector(
              selectedSkills: _learningSkills,
              filterCategory: cat,
              onToggle: (skill) => setState(() {
                if (_knownSkills.contains(skill)) return; // Can't learn what you know
                if (_learningSkills.contains(skill)) {
                  _learningSkills.remove(skill);
                } else {
                  _learningSkills.add(skill);
                }
              }),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 60),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildAvailabilityStep() {
    final days = [
      ('mon', 'Mon'), ('tue', 'Tue'), ('wed', 'Wed'),
      ('thu', 'Thu'), ('fri', 'Fri'), ('sat', 'Sat'), ('sun', 'Sun'),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your Availability 📅', style: AppTypography.h2),
          const SizedBox(height: 4),
          Text('When can you do learning sessions?', style: AppTypography.caption),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: days.map((d) {
              final active = _availability[d.$1] ?? false;
              return GestureDetector(
                onTap: () => setState(() => _availability[d.$1] = !active),
                child: AnimatedContainer(
                  duration: 200.ms,
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: active ? AppColors.primary : AppColors.border,
                      width: active ? 2 : 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      d.$2,
                      style: AppTypography.labelLarge.copyWith(
                        color: active ? AppColors.onPrimary : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildBioStep() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About You ✍️', style: AppTypography.h2),
          const SizedBox(height: 4),
          Text('A brief intro to help peers know you', style: AppTypography.caption),
          const SizedBox(height: 20),
          TextField(
            controller: _bioController,
            maxLines: 5,
            maxLength: 300,
            decoration: InputDecoration(
              hintText: 'e.g. I am a CS student passionate about mobile dev. Happy to exchange Flutter knowledge for design skills!',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _proficiencyRow(String skill) {
    final current = _proficiencies[skill] ?? ProficiencyLevel.beginner;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(skill, style: AppTypography.bodyMedium)),
          ...ProficiencyLevel.values.map((lvl) {
            final isSelected = current == lvl;
            return Padding(
              padding: const EdgeInsets.only(left: 4),
              child: GestureDetector(
                onTap: () => setState(() => _proficiencies[skill] = lvl),
                child: AnimatedContainer(
                  duration: 200.ms,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(
                    lvl.label[0],
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
