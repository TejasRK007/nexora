import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../navigation/app_router.dart';
import '../../../providers/auth_provider.dart';

/// First step before [SmartRoadmapScreen]: search + pick from profile [selectedSubjects].
class RoadmapHubScreen extends StatefulWidget {
  const RoadmapHubScreen({super.key});

  @override
  State<RoadmapHubScreen> createState() => _RoadmapHubScreenState();
}

class _RoadmapHubScreenState extends State<RoadmapHubScreen> {
  final TextEditingController _search = TextEditingController();

  /// Shown when profile has no subjects yet — tap still opens a roadmap by label.
  static const List<String> _suggestedTopics = [
    'Flutter',
    'Frontend Development',
    'DSA',
    'AI / ML',
    'Cybersecurity',
    'Python',
    'Mathematics',
    'Science',
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openRoadmapForSubject(String label) {
    Navigator.pushNamed(
      context,
      AppRouter.roadmap,
      arguments: {'subject': label, 'subjectName': label},
    );
  }

  void _openRoadmapFromSearch() {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    _openRoadmapForSubject(q);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUserData;
    final enrolled = List<String>.from(user?.selectedSubjects ?? []);
    final query = _search.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? enrolled
        : enrolled.where((s) => s.toLowerCase().contains(query)).toList();
    final suggestedFiltered = query.isEmpty
        ? _suggestedTopics
        : _suggestedTopics.where((s) => s.toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: AppColors.onSurface),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text('Learning roadmaps', style: AppTypography.h4),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pick a subject to open your roadmap (roadmap.sh–style path).',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.onSurfaceVariant, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _openRoadmapFromSearch(),
                    style: AppTypography.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'Search subjects or any topic…',
                      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceDim),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                      suffixIcon: _search.text.trim().isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.arrow_forward_rounded, color: AppColors.primary),
                              onPressed: _openRoadmapFromSearch,
                              tooltip: 'Open roadmap',
                            ),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                physics: const BouncingScrollPhysics(),
                children: [
                  if (context.watch<AuthProvider>().firebaseUser == null) ...[
                    Text('Continue as guest', style: AppTypography.labelLarge.copyWith(color: AppColors.onSurface)),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in to load subjects from your profile. You can still search any topic above or open a popular roadmap below.',
                      style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                  ] else ...[
                    Row(
                      children: [
                        Text('Your subjects', style: AppTypography.labelLarge.copyWith(color: AppColors.onSurface)),
                        const Spacer(),
                        Text(
                          '${enrolled.length} selected',
                          style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (enrolled.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'No subjects on your profile yet. Add them from Profile → Settings (Learning), or pick a suggestion below.',
                          style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant, height: 1.45),
                        ),
                      )
                    else if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'No subjects match your search.',
                          style: AppTypography.caption.copyWith(color: AppColors.warning),
                        ),
                      )
                    else
                      ...filtered.map((s) => _SubjectTile(label: s, onTap: () => _openRoadmapForSubject(s))),
                    const SizedBox(height: 24),
                  ],
                  Text('Popular roadmaps', style: AppTypography.labelLarge.copyWith(color: AppColors.onSurface)),
                  const SizedBox(height: 8),
                  Text(
                    'Quick open — same as roadmap.sh topic picks.',
                    style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  ...suggestedFiltered.map((s) => _SubjectTile(
                        label: s,
                        subtle: true,
                        onTap: () {
                          _search.text = s;
                          _openRoadmapForSubject(s);
                        },
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectTile extends StatelessWidget {
  const _SubjectTile({required this.label, required this.onTap, this.subtle = false});

  final String label;
  final VoidCallback onTap;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              color: subtle ? AppColors.surface.withValues(alpha: 0.6) : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: subtle ? AppColors.borderLight : AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      subtle ? Icons.explore_rounded : Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
