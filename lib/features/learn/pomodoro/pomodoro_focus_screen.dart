import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import 'models/pomodoro_phase.dart';
import 'pomodoro_provider.dart';
import 'widgets/pomodoro_timer_ring.dart';

/// Fullscreen immersive Pomodoro focus mode (dark, distraction-free).
class PomodoroFocusScreen extends StatefulWidget {
  const PomodoroFocusScreen({super.key});

  @override
  State<PomodoroFocusScreen> createState() => _PomodoroFocusScreenState();
}

class _PomodoroFocusScreenState extends State<PomodoroFocusScreen> with WidgetsBindingObserver {
  static const _bgTop = Color(0xFF0A1028);
  static const _bgBottom = Color(0xFF050814);
  static const _accent = Color(0xFF5C7CFA);
  static const _breakTint = Color(0xFF00BFA5);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _bgBottom,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      context.read<PomodoroProvider>().setUid(uid);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<PomodoroProvider>().notifyAppLifecycle(state);
  }

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _formatTotalFocus(int sec) {
    final h = sec ~/ 3600;
    final m = (sec % 3600) ~/ 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m';
    return '${sec}s';
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().firebaseUser?.uid;

    final vm = context.select<PomodoroProvider, ({PomodoroPhase phase, int remaining, bool paused, double progress, int round, int toward})>(
      (p) => (
        phase: p.phase,
        remaining: p.remainingSeconds,
        paused: p.isPaused,
        progress: p.progress,
        round: p.focusRoundDisplay,
        toward: p.completedTowardLong,
      ),
    );

    final phase = vm.phase;
    final isFocus = phase == PomodoroPhase.focus;
    final isLongBreak = phase == PomodoroPhase.longBreak;
    final ringColor = isLongBreak ? _breakTint : (isFocus ? _accent : _breakTint.withValues(alpha: 0.9));
    final glowColor = isLongBreak ? _breakTint : _accent;

    return Scaffold(
      backgroundColor: _bgBottom,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_bgTop, _bgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (uid != null) _StatsStrip(uid: uid, dayKey: _dayKey(DateTime.now()), formatTotal: _formatTotalFocus),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Text(
                        phase.label.toUpperCase(),
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white54,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (phase != PomodoroPhase.idle)
                        Text(
                          isLongBreak
                              ? 'Fourth focus done · recharge'
                              : 'Pomodoro ${vm.round} of 4',
                          style: AppTypography.bodySmall.copyWith(color: Colors.white38, fontSize: 13),
                        ),
                      const SizedBox(height: 36),
                      PomodoroTimerRing(
                        progress: vm.progress,
                        size: 280,
                        strokeWidth: 10,
                        trackColor: Colors.white.withValues(alpha: 0.08),
                        progressColor: ringColor,
                        glowColor: glowColor,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatClock(vm.remaining),
                              style: AppTypography.h1.copyWith(
                                color: Colors.white,
                                fontSize: 44,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                            if (vm.paused && phase != PomodoroPhase.idle)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Paused',
                                  style: AppTypography.caption.copyWith(color: Colors.white38),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      _SessionDots(phase: phase, completedTowardLong: vm.toward),
                      const SizedBox(height: 40),
                      if (phase == PomodoroPhase.idle)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () => context.read<PomodoroProvider>().startFocus(),
                          icon: const Icon(Icons.play_arrow_rounded, size: 28),
                          label: const Text('Start focus', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _RoundAction(
                              icon: vm.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                              label: vm.paused ? 'Resume' : 'Pause',
                              onTap: () {
                                final p = context.read<PomodoroProvider>();
                                if (vm.paused) {
                                  p.resume();
                                } else {
                                  p.pause();
                                }
                              },
                            ),
                            const SizedBox(width: 20),
                            _RoundAction(
                              icon: Icons.stop_rounded,
                              label: 'Reset',
                              subtle: true,
                              onTap: () => context.read<PomodoroProvider>().reset(),
                            ),
                          ],
                        ),
                      const SizedBox(height: 28),
                      Text(
                        '25 min focus · 5 min short break · 20 min long break after 4 sessions',
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(color: Colors.white30, height: 1.5, fontSize: 11),
                      ),
                      if (uid == null) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Sign in to sync focus time and streaks to your profile.',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(color: Colors.amber.shade200, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.uid, required this.dayKey, required this.formatTotal});

  final String uid;
  final String dayKey;
  final String Function(int sec) formatTotal;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('pomodoro_stats').doc(uid).snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data();
        final total = (data?['totalFocusSeconds'] as num?)?.toInt() ?? 0;
        final streak = (data?['currentStreak'] as num?)?.toInt() ?? 0;
        final daily = (data?['dailyFocusSec_$dayKey'] as num?)?.toInt() ?? 0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _miniStat('Today', formatTotal(daily)),
            const SizedBox(width: 12),
            _miniStat('Streak', '$streak d'),
            const SizedBox(width: 12),
            _miniStat('All-time', formatTotal(total)),
          ],
        );
      },
    );
  }

  Widget _miniStat(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(k, style: AppTypography.labelSmall.copyWith(color: Colors.white38, fontSize: 9)),
          Text(v, style: AppTypography.labelSmall.copyWith(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
        ],
      ),
    );
  }
}

class _SessionDots extends StatelessWidget {
  const _SessionDots({required this.phase, required this.completedTowardLong});

  final PomodoroPhase phase;
  final int completedTowardLong;

  @override
  Widget build(BuildContext context) {
    if (phase == PomodoroPhase.idle) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (i) {
        final done = i < completedTowardLong;
        final current = phase == PomodoroPhase.focus && i == completedTowardLong;
        final color = done
            ? const Color(0xFF5C7CFA)
            : current
                ? Colors.white.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.15);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: current ? 14 : 10,
          height: current ? 14 : 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? color : Colors.transparent,
            border: Border.all(color: color, width: 2),
            boxShadow: current
                ? [BoxShadow(color: const Color(0xFF5C7CFA).withValues(alpha: 0.45), blurRadius: 12, spreadRadius: 1)]
                : null,
          ),
        );
      }),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.label, required this.onTap, this.subtle = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: subtle ? Colors.white.withValues(alpha: 0.06) : const Color(0xFF5C7CFA).withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: subtle ? 0.1 : 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(label, style: AppTypography.labelLarge.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
