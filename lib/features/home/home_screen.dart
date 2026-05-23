import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/data_provider.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../../navigation/app_router.dart';
import '../../shared/widgets/nexora_card.dart';
import 'reviva_screen.dart';

/// Home Screen — real-time Firebase-driven dashboard
class HomeScreen extends StatefulWidget {
  final void Function(int index)? onSwitchTab;
  const HomeScreen({super.key, this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(child: Text('Please sign in')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: StreamBuilder<DocumentSnapshot>(
        stream: context.read<DataProvider>().getUserHomeStream(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final selectedSubjects = List<String>.from(data['selectedSubjects'] ?? []);
          final subjectMastery = Map<String, dynamic>.from(data['subjectMastery'] ?? {});
          final dailyGoal = Map<String, dynamic>.from(data['dailyGoal'] ?? {'target': 0, 'completed': 0});
          final weeklyHours = List<double>.from((data['weeklyStudyHours'] ?? [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]).map((e) => (e as num).toDouble()));
          final totalStudyMins = (data['totalStudyMinutes'] ?? 0) as num;
          final streakDays = (data['streakDays'] ?? 0) as num;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _buildDateStrip(),
                const SizedBox(height: 18),
                _buildWelcomeCard(selectedSubjects, streakDays.toInt()),
                const SizedBox(height: 20),
                _buildDailyGoal(dailyGoal, selectedSubjects),
                const SizedBox(height: 20),
                _buildOverallProgress(selectedSubjects, subjectMastery, totalStudyMins.toDouble()),
                const SizedBox(height: 20),
                _buildReviva(),
                const SizedBox(height: 20),
                _buildWeeklyProgressGraph(weeklyHours),
                const SizedBox(height: 20),
                _buildStudentNews(),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Date Strip ───────────────────────────────────────────────────────────

  Widget _buildDateStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(_formattedDate(), style: AppTypography.caption),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  String _formattedDate() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  // ── Section label ─────────────────────────────────────────────────────────

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.onSurfaceVariant,
          letterSpacing: 1.3,
          fontSize: 10,
        ),
      ),
    );
  }

  // ── 1. Welcome Card ────────────────────────────────────────────────

  Widget _buildWelcomeCard(List<String> subjects, int streak) {
    final hasSubjects = subjects.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Welcome back'),
        NexoraCard(
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.10),
              AppColors.primary.withValues(alpha: 0.03),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
          padding: const EdgeInsets.all(16),
          onTap: () => widget.onSwitchTab?.call(1),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasSubjects ? Icons.auto_awesome_rounded : Icons.explore_rounded,
                  color: AppColors.primary, size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasSubjects
                          ? '${subjects.length} subjects enrolled'
                          : 'Get Started',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasSubjects
                          ? (streak > 0 ? '🔥 $streak day streak! Keep going!' : 'Start your first lesson today!')
                          : 'Choose your subjects to begin learning.',
                      style: AppTypography.bodySmall.copyWith(height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Text(
                  hasSubjects ? 'Learn' : 'Start',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate(delay: 80.ms).fadeIn(duration: 380.ms).slideY(begin: 0.04, end: 0);
  }

  // ── 2. Daily Learning Goal ────────────────────────────────────────────────

  Widget _buildDailyGoal(Map<String, dynamic> goalData, List<String> subjects) {
    final target = (goalData['target'] ?? 0) as num;
    final completed = (goalData['completed'] ?? 0) as num;
    final progress = target > 0 ? (completed / target).clamp(0.0, 1.0) : 0.0;
    final remaining = (target - completed).clamp(0, target).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Daily learning goal'),
        NexoraCard(
          gradient: const LinearGradient(
            colors: [Color(0xFFEBF0FF), Color(0xFFE4ECFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.flag_rounded, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Today's Target", style: AppTypography.h4),
                        Text(
                          target == 0
                              ? 'No subjects selected yet'
                              : '${(progress * 100).round()}% completed · $remaining tasks left',
                          style: AppTypography.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (progress >= 0.5 ? AppColors.success : AppColors.warning).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: (progress >= 0.5 ? AppColors.success : AppColors.warning).withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      progress == 0 ? 'Start' : progress >= 0.5 ? 'On track' : 'Behind',
                      style: AppTypography.labelSmall.copyWith(
                        color: progress >= 0.5 ? AppColors.success : AppColors.warning,
                        fontSize: 10, fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress.toDouble(),
                        backgroundColor: AppColors.surfaceVariant,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('${(progress * 100).round()}%', style: AppTypography.labelMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
                ],
              ),
              if (subjects.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('YOUR SUBJECTS', style: AppTypography.labelSmall.copyWith(letterSpacing: 0.8, fontSize: 9, color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: subjects.map((s) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Text(s, style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.w600)),
                  )).toList(),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 42,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: subjects.isNotEmpty ? () => _showSubjectPicker(subjects) : null,
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text('Start Learning', style: AppTypography.labelMedium.copyWith(color: AppColors.onPrimary)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate(delay: 140.ms).fadeIn(duration: 380.ms).slideY(begin: 0.04, end: 0);
  }

  // ── 3. Overall Progress Card ──────────────────────────────────────────────

  Widget _buildOverallProgress(List<String> subjects, Map<String, dynamic> mastery, double totalMins) {
    final avgMastery = subjects.isEmpty ? 0.0 : mastery.values.fold(0.0, (a, b) => a + (b as num).toDouble()) / subjects.length;
    final masteredCount = mastery.values.where((v) => (v as num).toDouble() >= 0.7).length;
    final totalHours = totalMins / 60.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Overall progress'),
        NexoraCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircularPercentIndicator(
                radius: 58,
                lineWidth: 9,
                percent: avgMastery.clamp(0.0, 1.0),
                animation: true,
                animationDuration: 1400,
                circularStrokeCap: CircularStrokeCap.round,
                progressColor: AppColors.primary,
                backgroundColor: AppColors.surfaceVariant,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(avgMastery * 100).round()}%',
                      style: AppTypography.statNumber.copyWith(fontSize: 22, color: AppColors.primary),
                    ),
                    Text('Mastery', style: AppTypography.caption.copyWith(fontSize: 10)),
                  ],
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Learning Stats', style: AppTypography.h4),
                    const SizedBox(height: 14),
                    _progressStat(Icons.school_rounded, '${subjects.length} subjects', 'enrolled'),
                    const SizedBox(height: 10),
                    _progressStat(Icons.check_circle_rounded, '$masteredCount mastered', 'subjects ≥ 70%'),
                    const SizedBox(height: 10),
                    _progressStat(Icons.timer_rounded, '${totalHours.toStringAsFixed(1)}h', 'total study time'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate(delay: 200.ms).fadeIn(duration: 380.ms).slideY(begin: 0.04, end: 0);
  }

  Widget _progressStat(IconData icon, String value, String label) {
    return Row(
      children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: AppColors.primaryMuted,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 14, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppTypography.labelMedium.copyWith(fontSize: 12)),
            Text(label, style: AppTypography.caption.copyWith(fontSize: 10)),
          ],
        ),
      ],
    );
  }

  // ── 4. Reviva Button ──────────────────────────────────────────────────

  Widget _buildReviva() {
    return GestureDetector(
      onTap: () => _showRevivaSheet(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00897B), Color(0xFF004D40)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: const Color(0xFF00897B).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('Reviva', style: AppTypography.h4.copyWith(color: Colors.white)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(6)),
                      child: Text('AI', style: AppTypography.labelSmall.copyWith(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 3),
                  Text('Smart revision with spaced repetition', style: AppTypography.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85), fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
          ],
        ),
      ),
    ).animate(delay: 260.ms).fadeIn(duration: 380.ms).slideY(begin: 0.04, end: 0);
  }

  // ── Subject Picker Bottom Sheet ────────────────────────────────────────

  void _showSubjectPicker(List<String> subjects) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 20),
            Text('Choose a Subject', style: AppTypography.h3),
            const SizedBox(height: 6),
            Text('Select a subject to view its learning roadmap.', style: AppTypography.bodySmall.copyWith(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 20),
            ...subjects.asMap().entries.map((entry) {
              final i = entry.key;
              final subject = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, AppRouter.roadmap, arguments: {'subject': subject});
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Text(subject, style: AppTypography.labelMedium)),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.onSurfaceVariant),
                      ],
                    ),
                  ).animate(delay: Duration(milliseconds: 50 * i)).fadeIn(duration: 200.ms).slideX(begin: 0.05, end: 0),
                ),
              );
            }),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // ── Reviva Navigation ────────────────────────────────────────────────

  void _showRevivaSheet() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RevivaScreen()));
  }

  // ── 5. Weekly Progress Graph ──────────────────────────────────────────────

  Widget _buildWeeklyProgressGraph(List<double> hours) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final totalHrs = hours.fold(0.0, (a, b) => a + b);
    final maxY = hours.every((h) => h == 0) ? 5.0 : (hours.reduce((a, b) => a > b ? a : b) + 1).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Weekly progress'),
        NexoraCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primaryMuted,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.show_chart_rounded, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Study Time', style: AppTypography.h4),
                        Text('${totalHrs.toStringAsFixed(1)}h this week · Avg ${(totalHrs / 7).toStringAsFixed(1)}h/day',
                          style: AppTypography.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      totalHrs == 0 ? 'New' : '+${totalHrs.toStringAsFixed(1)}h',
                      style: AppTypography.labelSmall.copyWith(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              // Curved Line Chart (Worm Graph)
              SizedBox(
                height: 140,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 1,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: AppColors.borderLight,
                          strokeWidth: 1,
                          dashArray: [5, 5],
                        );
                      },
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            if (value < 0 || value >= days.length) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                days[value.toInt()],
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '${value.toInt()}h',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    minX: 0,
                    maxX: 6,
                    minY: 0,
                    maxY: maxY,
                    lineBarsData: [
                      LineChartBarData(
                        spots: List.generate(7, (i) => FlSpot(i.toDouble(), hours[i])),
                        isCurved: true,
                        gradient: AppColors.primaryGradient,
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            return FlDotCirclePainter(
                              radius: 4,
                              color: Colors.white,
                              strokeWidth: 2,
                              strokeColor: AppColors.primary,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary.withValues(alpha: 0.3),
                              AppColors.primary.withValues(alpha: 0.0),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 600.ms).scaleY(begin: 0.8, end: 1.0, curve: Curves.easeOutBack),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ],
    ).animate(delay: 320.ms).fadeIn(duration: 380.ms).slideY(begin: 0.04, end: 0);
  }

  // ── 6. Student News ────────────────────────────────────────────────

  Widget _buildStudentNews() {
    final newsItems = [
      {
        'title': 'Mid-Term Exam Schedule Released',
        'desc': 'Check the updated timetable for the upcoming mid-terms.',
        'date': 'Today',
        'icon': Icons.event_note_rounded,
        'color': AppColors.info,
      },
      {
        'title': 'Exam Form Submission Deadline',
        'desc': 'Last date to submit forms without late fee is Oct 25.',
        'date': 'Yesterday',
        'icon': Icons.assignment_late_rounded,
        'color': AppColors.warning,
      },
      {
        'title': 'New Scholarship Opportunities',
        'desc': 'Apply now for merit-based scholarships for the Fall semester.',
        'date': '2 days ago',
        'icon': Icons.school_rounded,
        'color': AppColors.success,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionLabel('Student News'),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRouter.notifications),
              child: Text(
                'View all ›',
                style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontSize: 11),
              ),
            ),
          ],
        ),
        ...newsItems.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final color = item['color'] as Color;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: NexoraCard(
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.pushNamed(context, AppRouter.notifications),
              child: Row(
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item['icon'] as IconData, color: color, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['title'] as String, style: AppTypography.labelMedium),
                        const SizedBox(height: 3),
                        Text(
                          item['desc'] as String,
                          style: AppTypography.caption.copyWith(fontSize: 10),
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item['date'] as String,
                    style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontSize: 10),
                  ),
                ],
              ),
            ).animate(delay: Duration(milliseconds: 380 + 70 * i)).fadeIn(duration: 300.ms).slideY(begin: 0.03, end: 0),
          );
        }),
      ],
    );
  }
}
