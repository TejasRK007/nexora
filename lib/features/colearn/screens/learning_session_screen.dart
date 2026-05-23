import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/nexora_card.dart';
import '../../../providers/auth_provider.dart';
import '../../../navigation/app_router.dart';
import '../models/learning_session_model.dart';
import '../providers/progress_provider.dart';

/// Screen to schedule, view, and manage learning sessions.
class LearningSessionScreen extends StatefulWidget {
  const LearningSessionScreen({super.key});

  @override
  State<LearningSessionScreen> createState() => _LearningSessionScreenState();
}

class _LearningSessionScreenState extends State<LearningSessionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid != null) context.read<ProgressProvider>().listenToProgress(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProgressProvider>();
    final upcoming = provider.upcomingSessions;
    final completed = provider.completedSessions;
    final dateFormat = DateFormat('MMM d, yyyy · HH:mm');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          backgroundColor: AppColors.scaffold,
          elevation: 0,
          title: Text('Learning Sessions', style: AppTypography.h3),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceVariant,
            labelStyle: AppTypography.labelLarge,
            tabs: const [Tab(text: 'Upcoming'), Tab(text: 'Completed')],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showScheduleDialog(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Schedule'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
        ),
        body: TabBarView(
          children: [
            _buildSessionList(upcoming, dateFormat, isUpcoming: true),
            _buildSessionList(completed, dateFormat, isUpcoming: false),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionList(List<LearningSessionModel> sessions, DateFormat fmt, {required bool isUpcoming}) {
    if (sessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isUpcoming ? Icons.calendar_today_rounded : Icons.check_circle_outline_rounded,
              size: 56, color: AppColors.onSurfaceDim,
            ),
            const SizedBox(height: 12),
            Text(isUpcoming ? 'No upcoming sessions' : 'No completed sessions', style: AppTypography.bodyMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      itemCount: sessions.length,
      itemBuilder: (ctx, i) {
        final s = sessions[i];
        return NexoraCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (s.callType == CallType.video ? AppColors.primary : AppColors.success)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      s.callType == CallType.video ? Icons.videocam_rounded : Icons.call_rounded,
                      color: s.callType == CallType.video ? AppColors.primary : AppColors.success,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.skillsExchanged.join(' ↔ '), style: AppTypography.labelLarge),
                        const SizedBox(height: 2),
                        Text(fmt.format(s.scheduledAt), style: AppTypography.caption),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor(s.completionStatus).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      s.completionStatus.label,
                      style: TextStyle(color: _statusColor(s.completionStatus), fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.timer_outlined, size: 14, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text('${s.durationMinutes} min', style: AppTypography.caption),
                  if (isUpcoming) ...[
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => Navigator.pushNamed(context, AppRouter.videoCall, arguments: {
                        'channelName': s.id,
                        'callType': s.callType.name,
                      }),
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text('Join'),
                      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                    ),
                  ],
                  if (!isUpcoming && s.completionStatus == SessionStatus.completed) ...[
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => Navigator.pushNamed(context, AppRouter.colearnReview, arguments: {
                        'sessionId': s.id,
                        'participants': s.participants,
                      }),
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: const Text('Review'),
                      style: TextButton.styleFrom(foregroundColor: AppColors.warning),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ).animate().fadeIn(duration: 300.ms, delay: Duration(milliseconds: 50 * i));
      },
    );
  }

  Color _statusColor(SessionStatus status) {
    switch (status) {
      case SessionStatus.scheduled: return AppColors.primary;
      case SessionStatus.inProgress: return AppColors.warning;
      case SessionStatus.completed: return AppColors.success;
      case SessionStatus.cancelled: return AppColors.error;
    }
  }

  void _showScheduleDialog(BuildContext context) {
    // Simple schedule dialog
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const _ScheduleSheet(),
    );
  }
}

class _ScheduleSheet extends StatefulWidget {
  const _ScheduleSheet();

  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<_ScheduleSheet> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 14, minute: 0);
  int _duration = 30;
  CallType _callType = CallType.video;
  final _skillsController = TextEditingController();

  @override
  void dispose() {
    _skillsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Schedule Session', style: AppTypography.h3),
          const SizedBox(height: 16),
          TextField(
            controller: _skillsController,
            decoration: const InputDecoration(
              hintText: 'Skills to exchange (e.g., Flutter, UI/UX)',
              prefixIcon: Icon(Icons.swap_horiz),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (date != null) setState(() => _selectedDate = date);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(DateFormat('MMM d').format(_selectedDate)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final time = await showTimePicker(context: context, initialTime: _selectedTime);
                    if (time != null) setState(() => _selectedTime = time);
                  },
                  icon: const Icon(Icons.access_time, size: 16),
                  label: Text(_selectedTime.format(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Duration:', style: AppTypography.labelMedium),
              const SizedBox(width: 8),
              ChoiceChip(label: const Text('30m'), selected: _duration == 30, onSelected: (_) => setState(() => _duration = 30)),
              const SizedBox(width: 6),
              ChoiceChip(label: const Text('60m'), selected: _duration == 60, onSelected: (_) => setState(() => _duration = 60)),
              const Spacer(),
              ChoiceChip(label: const Icon(Icons.videocam, size: 16), selected: _callType == CallType.video, onSelected: (_) => setState(() => _callType = CallType.video)),
              const SizedBox(width: 6),
              ChoiceChip(label: const Icon(Icons.call, size: 16), selected: _callType == CallType.voice, onSelected: (_) => setState(() => _callType = CallType.voice)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
                final scheduledAt = DateTime(
                  _selectedDate.year, _selectedDate.month, _selectedDate.day,
                  _selectedTime.hour, _selectedTime.minute,
                );
                final session = LearningSessionModel(
                  id: '',
                  participants: [uid],
                  skillsExchanged: _skillsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
                  scheduledAt: scheduledAt,
                  durationMinutes: _duration,
                  callType: _callType,
                );
                context.read<ProgressProvider>().scheduleSession(session);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Schedule', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
