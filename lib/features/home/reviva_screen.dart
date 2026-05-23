import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';

/// Reviva — Full-screen smart revision system with concept input and checklist.
class RevivaScreen extends StatefulWidget {
  const RevivaScreen({super.key});

  @override
  State<RevivaScreen> createState() => _RevivaScreenState();
}

class _RevivaScreenState extends State<RevivaScreen> {
  final Set<String> _expandedIds = {};
  bool _showInput = false;
  final _controller = TextEditingController();

  void _addConcept(String uid) {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    context.read<DataProvider>().addRevivaConcept(uid, text);
    _controller.clear();
    setState(() => _showInput = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildTimeline(int currentStep) {
    final steps = ['1', '3', '7', '20', '30'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(width: double.infinity, height: 1, color: AppColors.border),
        const SizedBox(height: 16),
        Text('SPACED REPETITION TIMELINE', style: AppTypography.labelSmall.copyWith(letterSpacing: 0.5, color: const Color(0xFF00897B), fontSize: 9, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(steps.length, (i) {
            final isDone = i < currentStep;
            final isNext = i == currentStep;
            return Expanded(
              child: Row(
                children: [
                  // Node
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: isDone ? const Color(0xFF00897B) : (isNext ? const Color(0xFF00897B).withValues(alpha: 0.2) : AppColors.surfaceVariant),
                      shape: BoxShape.circle,
                      border: Border.all(color: isDone || isNext ? const Color(0xFF00897B) : Colors.transparent, width: 2),
                    ),
                    child: Center(
                      child: isDone
                          ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                          : Text(steps[i], style: AppTypography.labelSmall.copyWith(
                              color: isNext ? const Color(0xFF00897B) : AppColors.onSurfaceDim,
                              fontSize: 10, fontWeight: FontWeight.w700,
                            )),
                    ),
                  ),
                  // Connector
                  if (i < steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: isDone ? const Color(0xFF00897B) : AppColors.surfaceVariant,
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final uid = auth.firebaseUser?.uid;

    if (uid == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: context.read<DataProvider>().getRevivaStream(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Scaffold(body: Center(child: Text('Error loading Reviva concepts', style: AppTypography.labelMedium)));
        
        final docs = snapshot.data?.docs ?? [];
        final doneCount = docs.where((d) => (d.data() as Map<String, dynamic>)['doneToday'] == true).length;

        return Scaffold(
          backgroundColor: AppColors.scaffold,
          body: SafeArea(
            child: Column(
              children: [
                // ── Top Bar ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('Reviva', style: AppTypography.h3),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00897B).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text('AI', style: AppTypography.labelSmall.copyWith(
                                    color: const Color(0xFF00897B), fontSize: 8, fontWeight: FontWeight.w800,
                                  )),
                                ),
                              ],
                            ),
                            Text('Smart revision with spaced repetition', style: AppTypography.caption.copyWith(fontSize: 11)),
                          ],
                        ),
                      ),
                      if (docs.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00897B).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$doneCount/${docs.length}',
                            style: AppTypography.labelSmall.copyWith(
                              color: const Color(0xFF00897B), fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Content ──
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),

                        // Info banner
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE0F2F1), Color(0xFFE8F5E9)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF00897B).withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFF00897B), Color(0xFF004D40)]),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('How Reviva Works', style: AppTypography.labelMedium.copyWith(
                                      color: const Color(0xFF004D40), fontWeight: FontWeight.w700,
                                    )),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Concepts follow a 1, 3, 7, 20, 30 day timeline. Completing a day moves you to the next step until finished.',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: const Color(0xFF004D40), fontSize: 11, height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 300.ms),

                        const SizedBox(height: 20),

                        // ── Add Concept Button / Input ──
                        GestureDetector(
                          onTap: () => setState(() => _showInput = !_showInput),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(
                              color: _showInput
                                  ? AppColors.surfaceLight
                                  : const Color(0xFF00897B).withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF00897B).withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _showInput ? Icons.close_rounded : Icons.add_circle_outline_rounded,
                                  color: const Color(0xFF00897B), size: 22,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _showInput ? 'Cancel' : 'Add Concept',
                                  style: AppTypography.labelMedium.copyWith(
                                    color: const Color(0xFF00897B), fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).animate(delay: 100.ms).fadeIn(duration: 300.ms),

                        // Input block
                        if (_showInput) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFF00897B).withValues(alpha: 0.3)),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF00897B).withValues(alpha: 0.08),
                                  blurRadius: 12, offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NEW CONCEPT',
                                  style: AppTypography.labelSmall.copyWith(
                                    letterSpacing: 1, color: const Color(0xFF00897B),
                                    fontSize: 9, fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _controller,
                                  autofocus: true,
                                  maxLength: 200,
                                  maxLines: 4,
                                  minLines: 3,
                                  decoration: InputDecoration(
                                    hintText: 'e.g. Newton\'s Third Law states that for every action...',
                                    hintStyle: AppTypography.bodySmall.copyWith(
                                      color: AppColors.onSurfaceDim, height: 1.5,
                                    ),
                                    filled: true,
                                    fillColor: AppColors.surfaceLight,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: AppColors.border),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: AppColors.border),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: Color(0xFF00897B), width: 1.5),
                                    ),
                                    contentPadding: const EdgeInsets.all(14),
                                    counterStyle: AppTypography.caption.copyWith(fontSize: 10),
                                  ),
                                  style: AppTypography.bodySmall.copyWith(height: 1.5),
                                  onSubmitted: (_) => _addConcept(uid),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  height: 44,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _addConcept(uid),
                                    icon: const Icon(Icons.check_rounded, size: 18),
                                    label: Text('Done', style: AppTypography.labelMedium.copyWith(color: Colors.white)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF00897B),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.05, end: 0),
                        ],

                        const SizedBox(height: 24),

                        // ── Today's Revise List ──
                        Text(
                          "TODAY'S REVISE LIST",
                          style: AppTypography.labelSmall.copyWith(
                            letterSpacing: 1, color: AppColors.onSurfaceVariant,
                            fontSize: 10, fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (docs.isEmpty && !snapshot.hasData)
                          const Center(child: CircularProgressIndicator())
                        else if (docs.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 56, height: 56,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00897B).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFF00897B), size: 28),
                                ),
                                const SizedBox(height: 14),
                                Text('No concepts yet', style: AppTypography.labelLarge.copyWith(color: AppColors.onSurfaceDim)),
                                const SizedBox(height: 6),
                                Text(
                                  'Tap "Add Concept" above to start building\nyour revision list.',
                                  style: AppTypography.caption.copyWith(fontSize: 11, height: 1.4),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ).animate(delay: 200.ms).fadeIn(duration: 300.ms)
                        else
                          ...List.generate(docs.length, (i) {
                            final doc = docs[i];
                            final c = doc.data() as Map<String, dynamic>;
                            final isDoneToday = c['doneToday'] == true;
                            final currentStep = c['currentStep'] ?? 0;
                            final isExpanded = _expandedIds.contains(doc.id);
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedIds.remove(doc.id);
                                    } else {
                                      _expandedIds.add(doc.id);
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isDoneToday ? AppColors.success.withValues(alpha: 0.06) : AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isDoneToday ? AppColors.success.withValues(alpha: 0.3) : AppColors.border,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              final newDone = !isDoneToday;
                                              final newStep = newDone ? (currentStep + 1).clamp(0, 5) : (currentStep - 1).clamp(0, 5);
                                              context.read<DataProvider>().updateRevivaConcept(uid, doc.id, newStep as int, newDone);
                                            },
                                            child: Container(
                                              width: 24, height: 24,
                                              margin: const EdgeInsets.only(top: 2),
                                              decoration: BoxDecoration(
                                                color: isDoneToday ? AppColors.success : Colors.transparent,
                                                borderRadius: BorderRadius.circular(7),
                                                border: Border.all(
                                                  color: isDoneToday ? AppColors.success : AppColors.onSurfaceVariant,
                                                  width: 2,
                                                ),
                                              ),
                                              child: isDoneToday
                                                  ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Text(
                                              c['title'] as String? ?? 'Concept',
                                              style: AppTypography.bodySmall.copyWith(
                                                decoration: isDoneToday ? TextDecoration.lineThrough : null,
                                                color: isDoneToday ? AppColors.onSurfaceDim : AppColors.onSurface,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: () => context.read<DataProvider>().deleteRevivaConcept(uid, doc.id),
                                            child: Container(
                                              width: 28, height: 28,
                                              margin: const EdgeInsets.only(top: 1),
                                              decoration: BoxDecoration(
                                                color: AppColors.error.withValues(alpha: 0.08),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Icon(Icons.close_rounded, size: 14, color: AppColors.error.withValues(alpha: 0.6)),
                                            ),
                                          ),
                                        ],
                                      ),
                                      // Timeline
                                      if (isExpanded)
                                        _buildTimeline(currentStep).animate().fadeIn(duration: 200.ms).slideY(begin: -0.1, end: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ).animate(delay: Duration(milliseconds: 80 * i)).fadeIn(duration: 250.ms).slideX(begin: 0.04, end: 0);
                          }),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    );
  }
}
