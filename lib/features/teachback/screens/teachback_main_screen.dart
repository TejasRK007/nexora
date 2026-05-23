import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/nexora_card.dart';
import '../../../providers/auth_provider.dart';
import '../providers/teachback_provider.dart';
import '../widgets/teachback_widgets.dart';

class TeachBackMainScreen extends StatefulWidget {
  const TeachBackMainScreen({super.key});
  @override
  State<TeachBackMainScreen> createState() => _TeachBackMainScreenState();
}

class _TeachBackMainScreenState extends State<TeachBackMainScreen> {
  List<TextEditingController> _answerControllers = [];
  String? _controllerKey;

  String _uid(BuildContext ctx) =>
      ctx.read<AuthProvider>().firebaseUser?.uid ?? 'anonymous';

  void _syncControllers(TeachBackProvider tb) {
    final session = tb.generatedSession;
    if (session == null) {
      for (var c in _answerControllers) {
        c.dispose();
      }
      _answerControllers = [];
      _controllerKey = null;
      return;
    }
    final key = session.detectedTopic + session.questions.length.toString();
    if (_controllerKey != key) {
      for (var c in _answerControllers) {
        c.dispose();
      }
      _answerControllers =
          session.questions.map((_) => TextEditingController()).toList();
      _controllerKey = key;
    }
  }

  bool get _allAnswered =>
      _answerControllers.isNotEmpty &&
      _answerControllers.every((c) => c.text.trim().length >= 5);

  @override
  void dispose() {
    for (var c in _answerControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TeachBackProvider(),
      builder: (ctx, _) {
        final tb = ctx.watch<TeachBackProvider>();
        _syncControllers(tb);
        return Scaffold(
          backgroundColor: AppColors.scaffold,
          body: SafeArea(
            child: Column(children: [
              _topBar(ctx, tb),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (tb.error != null) _errorCard(tb.error!),
                      if (tb.phase == TeachBackPhase.idle) _idleSection(ctx, tb),
                      if (tb.phase == TeachBackPhase.recording) _recordingSection(ctx, tb),
                      if (tb.isLoading) _loadingCard(tb.loadingMessage),
                      if (tb.phase == TeachBackPhase.answering) _answeringSection(ctx, tb),
                      if (tb.phase == TeachBackPhase.complete && tb.analysis != null)
                        _completeSection(ctx, tb),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  // ── Top Bar ─────────────────────────────────────────────────
  Widget _topBar(BuildContext ctx, TeachBackProvider tb) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.onSurface),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('TeachBack AI', style: AppTypography.h4),
          Text('Speak freely — Nexora listens', style: AppTypography.caption),
        ])),
        if (tb.phase == TeachBackPhase.complete || tb.phase == TeachBackPhase.answering)
          GestureDetector(
            onTap: () { setState(() { _controllerKey = null; }); tb.reset(); },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.refresh_rounded, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Text('New', style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
      ]),
    );
  }

  // ── IDLE ────────────────────────────────────────────────────
  Widget _idleSection(BuildContext ctx, TeachBackProvider tb) {
    return Column(children: [
      const SizedBox(height: 20),
      NexoraCard(
        padding: const EdgeInsets.all(28),
        gradient: const LinearGradient(
          colors: [Color(0xFFEEF2FF), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
        child: Column(children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 20, spreadRadius: 2)],
            ),
            child: const Icon(Icons.record_voice_over_rounded, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 20),
          Text('Explain Any Concept', style: AppTypography.h3.copyWith(color: AppColors.onSurface)),
          const SizedBox(height: 10),
          Text(
            'Tap the mic and explain any topic you\'ve been studying — in your own words. Nexora will listen, understand, and ask you targeted questions.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceVariant, height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8, runSpacing: 6,
            alignment: WrapAlignment.center,
            children: ['Photosynthesis', 'Recursion', 'Newton\'s Laws', 'SQL Joins', 'Thermodynamics']
              .map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(t, style: AppTypography.labelSmall.copyWith(color: AppColors.primary)),
              )).toList(),
          ),
          const SizedBox(height: 28),
          RecordButton(isRecording: false, isPaused: false, onTap: tb.startRecording, size: 76),
          const SizedBox(height: 12),
          Text('Tap to start recording', style: AppTypography.caption),
        ]),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),
    ]);
  }

  // ── RECORDING ───────────────────────────────────────────────
  Widget _recordingSection(BuildContext ctx, TeachBackProvider tb) {
    return Column(children: [
      const SizedBox(height: 16),
      NexoraCard(
        padding: const EdgeInsets.all(24),
        border: Border.all(color: const Color(0xFFE53935).withValues(alpha: 0.3)),
        child: Column(children: [
          Text(
            tb.formattedDuration,
            style: AppTypography.h1.copyWith(
              color: tb.isPaused ? AppColors.onSurfaceVariant : const Color(0xFFE53935),
              fontWeight: FontWeight.w800, letterSpacing: 3,
            ),
          ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Colors.white30),
          const SizedBox(height: 4),
          Text(
            tb.isPaused ? 'Paused — tap ▶ to continue' : 'Listening… explain freely',
            style: AppTypography.caption.copyWith(color: tb.isPaused ? AppColors.onSurfaceVariant : const Color(0xFFE53935)),
          ),
          const SizedBox(height: 20),
          WaveformWidget(isActive: tb.isRecording && !tb.isPaused, color: const Color(0xFFE53935)),
          const SizedBox(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            // Pause / Resume
            _circleBtn(
              icon: tb.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              onTap: tb.isPaused ? tb.resumeRecording : tb.pauseRecording,
            ),
            const SizedBox(width: 20),
            // Stop → analyse
            RecordButton(isRecording: true, isPaused: tb.isPaused, onTap: tb.stopAndGenerateQuestions, size: 72),
            const SizedBox(width: 20),
            // Cancel
            _circleBtn(icon: Icons.close_rounded, onTap: tb.cancelRecording),
          ]),
          const SizedBox(height: 12),
          Text('Tap ■ to stop — Nexora will generate questions', style: AppTypography.caption, textAlign: TextAlign.center),
        ]),
      ).animate().fadeIn(duration: 300.ms),
    ]);
  }

  Widget _circleBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50, height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceLight,
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.onSurface, size: 22),
      ),
    );
  }

  // ── LOADING ─────────────────────────────────────────────────
  Widget _loadingCard(String msg) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: NexoraCard(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 22),
          ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1200.ms, color: Colors.white30),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(msg, style: AppTypography.labelLarge),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          ])),
        ]),
      ).animate().fadeIn(duration: 300.ms),
    );
  }

  // ── ERROR ───────────────────────────────────────────────────
  Widget _errorCard(String msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: AppTypography.bodySmall.copyWith(color: AppColors.error, height: 1.4))),
        ]),
      ).animate().fadeIn().slideY(begin: -0.1),
    );
  }

  // ── ANSWERING ───────────────────────────────────────────────
  Widget _answeringSection(BuildContext ctx, TeachBackProvider tb) {
    final session = tb.generatedSession!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),
      // Detected topic card
      NexoraCard(
        padding: const EdgeInsets.all(16),
        gradient: const LinearGradient(colors: [Color(0xFFEEF2FF), Color(0xFFFFFFFF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.lightbulb_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(session.detectedSubject, style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
            Text(session.detectedTopic, style: AppTypography.h4),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Text('Detected', style: AppTypography.labelSmall.copyWith(color: AppColors.success, fontWeight: FontWeight.w600)),
          ),
        ]),
      ).animate().fadeIn(duration: 400.ms),

      if (session.initialFeedback.isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF00897B).withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF00897B).withValues(alpha: 0.2)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('🤖', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Text(session.initialFeedback, style: AppTypography.bodyMedium.copyWith(height: 1.5, color: AppColors.onSurface))),
          ]),
        ).animate(delay: 150.ms).fadeIn(duration: 300.ms),
      ],

      const SizedBox(height: 20),
      Text('Nexora\'s Follow-up Questions', style: AppTypography.h3).animate(delay: 200.ms).fadeIn(),
      const SizedBox(height: 4),
      Text('Answer each question to the best of your ability', style: AppTypography.caption).animate(delay: 250.ms).fadeIn(),
      const SizedBox(height: 14),

      // Question + Answer blocks
      ...session.questions.asMap().entries.map((entry) {
        final i = entry.key;
        final q = entry.value;
        final diffColor = switch (q.difficulty) {
          'easy' => const Color(0xFF4CAF50),
          'hard' => const Color(0xFFE53935),
          _ => const Color(0xFFFF9800),
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: NexoraCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(8)),
                  child: Center(child: Text('${i + 1}', style: AppTypography.labelMedium.copyWith(color: Colors.white))),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(q.question, style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600, height: 1.4))),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: diffColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text(q.difficulty, style: AppTypography.labelSmall.copyWith(color: diffColor, fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 12),
              StatefulBuilder(builder: (ctx2, setInner) {
                return TextField(
                  controller: _answerControllers[i],
                  maxLines: 4,
                  style: AppTypography.bodyMedium,
                  onChanged: (_) => setInner(() {}),
                  decoration: InputDecoration(
                    hintText: 'Type your answer here…',
                    hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceDim),
                    filled: true,
                    fillColor: AppColors.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.4), width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                    suffixIcon: _answerControllers[i].text.trim().length >= 5
                        ? const Icon(Icons.check_circle_rounded, color: Color(0xFF4CAF50), size: 18)
                        : null,
                  ),
                );
              }),
            ]),
          ).animate(delay: Duration(milliseconds: 300 + i * 100)).fadeIn(duration: 350.ms).slideY(begin: 0.05, end: 0),
        );
      }),

      const SizedBox(height: 8),
      // Submit button — rebuilds with outer setState for enabled state
      StatefulBuilder(builder: (ctx2, setBtn) {
        // Attach listeners once
        for (var c in _answerControllers) {
          c.removeListener(() => setBtn(() {}));
          c.addListener(() => setBtn(() {}));
        }
        final enabled = _allAnswered && tb.phase == TeachBackPhase.answering;
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: enabled ? () => tb.submitAnswers(_uid(ctx), _answerControllers.map((c) => c.text.trim()).toList()) : null,
            icon: Icon(enabled ? Icons.send_rounded : Icons.lock_rounded, size: 18),
            label: Text(enabled ? 'Submit All Answers' : 'Answer all questions to continue'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              disabledBackgroundColor: AppColors.surfaceVariant,
              foregroundColor: Colors.white,
              disabledForegroundColor: AppColors.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        );
      }).animate(delay: 500.ms).fadeIn(),
    ]);
  }

  // ── COMPLETE ────────────────────────────────────────────────
  Widget _completeSection(BuildContext ctx, TeachBackProvider tb) {
    final a = tb.analysis!;
    final session = tb.generatedSession;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),

      // Header
      if (session != null)
        Center(
          child: Column(children: [
            Text('Analysis Complete', style: AppTypography.h3).animate().fadeIn(),
            const SizedBox(height: 6),
            Text('${session.detectedSubject} · ${session.detectedTopic}', style: AppTypography.caption).animate(delay: 100.ms).fadeIn(),
            const SizedBox(height: 14),
            MasteryBadge(masteryLevel: a.masteryLevel).animate(delay: 150.ms).fadeIn().scale(begin: const Offset(0.8, 0.8)),
          ]),
        ),

      const SizedBox(height: 20),

      // Score rings
      Row(children: [
        Expanded(child: NexoraCard(padding: const EdgeInsets.all(16), child: ScoreRing(score: a.conceptualScore, label: 'Conceptual', color: AppColors.primary))),
        const SizedBox(width: 10),
        Expanded(child: NexoraCard(padding: const EdgeInsets.all(16), child: ScoreRing(score: a.clarityScore, label: 'Clarity', color: const Color(0xFF00897B)))),
        const SizedBox(width: 10),
        Expanded(child: NexoraCard(padding: const EdgeInsets.all(16), child: ScoreRing(score: a.confidenceScore, label: 'Confidence', color: const Color(0xFF5E35B1)))),
      ]).animate(delay: 200.ms).fadeIn(duration: 500.ms).slideY(begin: 0.08, end: 0),

      const SizedBox(height: 16),

      // Progress bars
      NexoraCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Score Breakdown', style: AppTypography.labelLarge),
        const SizedBox(height: 14),
        AnimatedProgressBar(label: 'Conceptual Understanding', value: a.conceptualScore / 100, color: AppColors.primary),
        const SizedBox(height: 10),
        AnimatedProgressBar(label: 'Clarity of Explanation', value: a.clarityScore / 100, color: const Color(0xFF00897B)),
        const SizedBox(height: 10),
        AnimatedProgressBar(label: 'Confidence Level', value: a.confidenceScore / 100, color: const Color(0xFF5E35B1)),
        const SizedBox(height: 10),
        AnimatedProgressBar(label: 'Overall Score', value: a.overallScore / 100, color: const Color(0xFFFF9800)),
      ])).animate(delay: 300.ms).fadeIn(),

      const SizedBox(height: 16),

      // AI Feedback
      if (a.aiFeedback.isNotEmpty)
        NexoraCard(
          padding: const EdgeInsets.all(16),
          gradient: const LinearGradient(colors: [Color(0xFFEEF2FF), Color(0xFFE8F5E9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 32, height: 32, decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 16)),
              const SizedBox(width: 10),
              Text('Nexora Feedback', style: AppTypography.labelLarge.copyWith(color: AppColors.primary)),
            ]),
            const SizedBox(height: 12),
            MarkdownBody(data: a.aiFeedback, styleSheet: MarkdownStyleSheet(p: AppTypography.bodyMedium.copyWith(height: 1.6))),
          ]),
        ).animate(delay: 380.ms).fadeIn(),

      const SizedBox(height: 14),

      TeachBackSection(title: 'Strengths', icon: Icons.check_circle_rounded, color: const Color(0xFF2E7D32), items: a.strengths, startExpanded: true).animate(delay: 430.ms).fadeIn(),
      const SizedBox(height: 10),
      TeachBackSection(title: 'Areas to Improve', icon: Icons.trending_up_rounded, color: const Color(0xFFF57C00), items: a.weaknesses).animate(delay: 470.ms).fadeIn(),
      const SizedBox(height: 10),
      TeachBackSection(title: 'Missing Concepts', icon: Icons.lightbulb_outline_rounded, color: AppColors.primary, items: a.missingConcepts).animate(delay: 500.ms).fadeIn(),
      if (a.misconceptions.isNotEmpty) ...[
        const SizedBox(height: 10),
        TeachBackSection(title: 'Misconceptions', icon: Icons.warning_amber_rounded, color: AppColors.error, items: a.misconceptions).animate(delay: 530.ms).fadeIn(),
      ],
      const SizedBox(height: 10),
      TeachBackSection(title: 'Improvement Roadmap', icon: Icons.map_rounded, color: const Color(0xFF5E35B1), items: a.improvementSuggestions).animate(delay: 560.ms).fadeIn(),

      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () { setState(() { _controllerKey = null; }); tb.reset(); },
          icon: const Icon(Icons.mic_rounded, size: 18),
          label: const Text('Explain Another Concept'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary, foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
        ),
      ).animate(delay: 600.ms).fadeIn().slideY(begin: 0.1),
    ]);
  }
}
