import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/review_model.dart';
import '../providers/progress_provider.dart';
import '../widgets/rating_stars.dart';

/// Post-session review screen with star ratings and comments.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int _communication = 0;
  int _teaching = 0;
  int _punctuality = 0;
  int _collaboration = 0;
  final _commentController = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final sessionId = args?['sessionId'] as String? ?? '';
    final participants = List<String>.from(args?['participants'] ?? []);
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';

    // reviewee is the other participant
    final revieweeId = participants.firstWhere((id) => id != uid, orElse: () => '');

    final review = ReviewModel(
      id: '',
      reviewerId: uid,
      revieweeId: revieweeId,
      sessionId: sessionId,
      communication: _communication,
      teachingQuality: _teaching,
      punctuality: _punctuality,
      collaboration: _collaboration,
      comment: _commentController.text.trim().isNotEmpty ? _commentController.text.trim() : null,
      createdAt: DateTime.now(),
    );

    await context.read<ProgressProvider>().submitReview(review);
    setState(() => _submitted = true);
  }

  bool get _isValid => _communication > 0 && _teaching > 0 && _punctuality > 0 && _collaboration > 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        title: Text('Rate Your Peer', style: AppTypography.h3),
      ),
      body: _submitted ? _buildSuccess() : _buildForm(),
    );
  }

  Widget _buildSuccess() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success.withValues(alpha: 0.15),
            ),
            child: const Icon(Icons.check_rounded, size: 48, color: AppColors.success),
          ),
          const SizedBox(height: 16),
          Text('Review Submitted! 🎉', style: AppTypography.h2),
          const SizedBox(height: 8),
          Text('Thanks for helping improve the community', style: AppTypography.caption),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How was your learning session?', style: AppTypography.h4),
          const SizedBox(height: 4),
          Text('Your honest feedback helps peers improve', style: AppTypography.caption),
          const SizedBox(height: 24),
          _ratingRow('Communication 💬', _communication, (v) => setState(() => _communication = v)),
          _ratingRow('Teaching Quality 📚', _teaching, (v) => setState(() => _teaching = v)),
          _ratingRow('Punctuality ⏰', _punctuality, (v) => setState(() => _punctuality = v)),
          _ratingRow('Collaboration 🤝', _collaboration, (v) => setState(() => _collaboration = v)),
          const SizedBox(height: 20),
          Text('Comments (optional)', style: AppTypography.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _commentController,
            maxLines: 3,
            maxLength: 200,
            decoration: InputDecoration(
              hintText: 'Share your experience...',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isValid ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                disabledBackgroundColor: AppColors.border,
              ),
              child: Text('Submit Review', style: AppTypography.buttonText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingRow(String label, int value, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.labelLarge),
          const SizedBox(height: 6),
          RatingStars(rating: value, onRatingChanged: onChanged),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}
