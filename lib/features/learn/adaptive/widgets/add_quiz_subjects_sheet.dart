import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/data_provider.dart';
import '../../../../shared/widgets/nexora_button.dart';
import '../models/adaptive_enrollment_matcher.dart';
import '../models/adaptive_topic_catalog.dart';

/// Opens a bottom sheet to add catalog subject areas to the user's profile ([selectedSubjects] merge).
Future<void> showManageQuizSubjectsSheet(BuildContext context) async {
  final uid = context.read<AuthProvider>().firebaseUser?.uid;
  final enrolled = List<String>.from(context.read<AuthProvider>().currentUserData?.selectedSubjects ?? []);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _ManageQuizSubjectsBody(
        uid: uid,
        initialEnrolled: enrolled,
      );
    },
  );
}

bool _enrolledContainsLabel(String label, List<String> enrolled) {
  final l = label.toLowerCase();
  return enrolled.any((e) => e.trim().toLowerCase() == l);
}

class _ManageQuizSubjectsBody extends StatefulWidget {
  const _ManageQuizSubjectsBody({
    required this.uid,
    required this.initialEnrolled,
  });

  final String? uid;
  final List<String> initialEnrolled;

  @override
  State<_ManageQuizSubjectsBody> createState() => _ManageQuizSubjectsBodyState();
}

class _ManageQuizSubjectsBodyState extends State<_ManageQuizSubjectsBody> {
  late Map<String, bool> _checked;

  static const _hints = <String, String>{
    'Mathematics': 'Algebra, calculus, statistics, and related quizzes',
    'Science': 'Physics, chemistry, biology, and applied science topics',
    'Computer science': 'OS, databases, networks, systems',
    'Programming': 'Python, Flutter, DSA-style coding',
    'Data': 'SQL and data-focused quizzes',
  };

  @override
  void initState() {
    super.initState();
    final labels = AdaptiveTopicCatalog.groupedBySubject().keys.toList();
    _checked = {
      for (final L in labels)
        L: _enrolledContainsLabel(L, widget.initialEnrolled) ||
            AdaptiveEnrollmentMatcher.labelCoveredByEnrollment(L, widget.initialEnrolled),
    };
  }

  Future<void> _save() async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final uid = widget.uid;
    if (uid == null) {
      if (context.mounted) nav.pop();
      if (context.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Sign in to save subjects to your profile.')),
        );
      }
      return;
    }

    final toAdd = <String>[];
    for (final e in _checked.entries) {
      if (!e.value) continue;
      if (_enrolledContainsLabel(e.key, widget.initialEnrolled)) continue;
      if (AdaptiveEnrollmentMatcher.labelCoveredByEnrollment(e.key, widget.initialEnrolled)) continue;
      toAdd.add(e.key);
    }

    if (toAdd.isEmpty) {
      if (context.mounted) nav.pop();
      return;
    }

    try {
      final data = context.read<DataProvider>();
      final auth = context.read<AuthProvider>();
      await data.appendUserSubjects(uid, toAdd);
      if (!context.mounted) return;
      await auth.refreshCurrentUser();
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Added: ${toAdd.join(', ')}')),
      );
      nav.pop();
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AdaptiveTopicCatalog.groupedBySubject().keys.toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Text('Subject areas for quizzes', style: AppTypography.h4),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'We match your onboarding subjects automatically. Turn on more areas to unlock those quizzes and save them to your profile.',
                  style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant, height: 1.35),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    for (final L in labels)
                      CheckboxListTile(
                        value: _checked[L] ?? false,
                        onChanged: (v) => setState(() => _checked[L] = v ?? false),
                        title: Text(L, style: AppTypography.labelLarge),
                        subtitle: Text(
                          _hints[L] ?? 'Adaptive quiz topics',
                          style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: NexoraButton(
                        label: 'Cancel',
                        variant: NexoraButtonVariant.outlined,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: NexoraButton(
                        label: 'Save to profile',
                        icon: Icons.save_rounded,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
