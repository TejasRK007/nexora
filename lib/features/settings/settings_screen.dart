import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/nexora_card.dart';
import '../../shared/widgets/nexora_button.dart';
import '../../services/seed_service.dart';
import '../../providers/auth_provider.dart';
import '../learn/adaptive/widgets/add_quiz_subjects_sheet.dart';
import 'package:provider/provider.dart';

/// Profile & Settings Screen — EduMind style with circular avatar.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _darkModeFocus = true;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUserData;
    final name = user?.name ?? 'Student';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';
    final path = user?.selectedPath ?? 'Advanced Physics Student';

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              // Header
              Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Text('N', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.onPrimary))),
                  ),
                  const SizedBox(width: 12),
                  Text('Nexora', style: AppTypography.h3.copyWith(fontSize: 18)),
                  const Spacer(),
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                    child: const Icon(Icons.notifications_outlined, color: AppColors.onSurface, size: 20),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Circular avatar
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 100, height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.primaryGradient,
                            boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 20, spreadRadius: 4)],
                          ),
                          child: Center(child: Text(initial, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: AppColors.onPrimary))),
                        ),
                        Positioned(
                          right: 0, bottom: 0,
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primary, width: 2),
                            ),
                            child: const Icon(Icons.edit_rounded, size: 14, color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(name, style: AppTypography.h2),
                    const SizedBox(height: 4),
                    Text(path, style: AppTypography.bodySmall.copyWith(color: AppColors.primary)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text('Online', style: AppTypography.caption.copyWith(color: AppColors.success)),
                      ],
                    ),
                  ],
                ),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 28),

              Text('LEARNING', style: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant, letterSpacing: 1.2)),
              const SizedBox(height: 12),
              NexoraCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.quiz_rounded, color: AppColors.primary, size: 22),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Quiz subjects', style: AppTypography.labelLarge)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Controls which topics appear in Adaptive Challenge and ties into your home goals.',
                      style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant, height: 1.35),
                    ),
                    const SizedBox(height: 12),
                    if ((user?.selectedSubjects ?? []).isEmpty)
                      Text('No subjects saved yet.', style: AppTypography.caption)
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: user!.selectedSubjects
                            .map(
                              (s) => Chip(
                                label: Text(s, style: AppTypography.labelSmall),
                                visualDensity: VisualDensity.compact,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 14),
                    NexoraButton(
                      label: 'Add or manage subject areas',
                      icon: Icons.edit_note_rounded,
                      variant: NexoraButtonVariant.outlined,
                      onPressed: () async {
                        await showManageQuizSubjectsSheet(context);
                        if (!context.mounted) return;
                        await context.read<AuthProvider>().refreshCurrentUser();
                        if (!context.mounted) return;
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ACCOUNT section
              Text('ACCOUNT', style: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant, letterSpacing: 1.2)),
              const SizedBox(height: 12),
              _buildAccountItem('Personal Information', Icons.person_outline_rounded, () {}),
              const SizedBox(height: 8),
              _buildAccountItem('Password & Security', Icons.lock_outline_rounded, () {}),
              const SizedBox(height: 8),
              _buildAccountItem('Subscription Plan', Icons.diamond_outlined, () {}, trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                child: Text('PRO', style: AppTypography.labelSmall.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w700, fontSize: 10)),
              )),

              const SizedBox(height: 28),

              // PREFERENCES section
              Text('PREFERENCES', style: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant, letterSpacing: 1.2)),
              const SizedBox(height: 12),
              _buildToggleItem('Push Notifications', Icons.notifications_active_rounded, _pushNotifications, (v) => setState(() => _pushNotifications = v)),
              const SizedBox(height: 8),
              _buildToggleItem('Dark Mode Focus', Icons.dark_mode_rounded, _darkModeFocus, (v) => setState(() => _darkModeFocus = v)),

              const SizedBox(height: 28),

              // SUPPORT section
              Text('SUPPORT', style: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant, letterSpacing: 1.2)),
              const SizedBox(height: 12),
              _buildAccountItem('Help Center', Icons.help_outline_rounded, () {}),
              const SizedBox(height: 8),
              _buildAccountItem('Report a Problem', Icons.bug_report_outlined, () {}),
              const SizedBox(height: 8),
              _buildAccountItem('Privacy Policy', Icons.privacy_tip_outlined, () {}),
              
              // TEMP SEED BUTTON
              const SizedBox(height: 28),
              NexoraButton(
                label: 'Seed Database (Temp)',
                variant: NexoraButtonVariant.primary,
                icon: Icons.cloud_upload_rounded,
                onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seeding started...')));
                  try {
                    await SeedService().seedDatabase();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seeding complete! Check Firebase.')));
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                },
              ),

              const SizedBox(height: 28),

              NexoraButton(
                label: 'Sign Out',
                variant: NexoraButtonVariant.outlined,
                icon: Icons.logout_rounded,
                onPressed: () async {
                  await context.read<AuthProvider>().signOut();
                  if (!context.mounted) return;
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/auth',
                    (_) => false,
                  );
                },
              ),
              const SizedBox(height: 12),
              Center(child: Text('Nexora v1.0.0', style: AppTypography.caption.copyWith(fontSize: 11))),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountItem(String title, IconData icon, VoidCallback onTap, {Widget? trailing}) {
    return NexoraCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.onSurface, size: 22),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: AppTypography.bodyMedium)),
          if (trailing != null) ...[trailing, const SizedBox(width: 8)],
          const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceVariant, size: 22),
        ],
      ),
    );
  }

  Widget _buildToggleItem(String title, IconData icon, bool value, ValueChanged<bool> onChanged) {
    return NexoraCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.onSurface, size: 22),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: AppTypography.bodyMedium)),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
            inactiveTrackColor: AppColors.surfaceVariant,
          ),
        ],
      ),
    );
  }
}
