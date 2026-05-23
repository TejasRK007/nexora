import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

import '../../shared/widgets/nexora_button.dart';
import '../../navigation/app_router.dart';

/// Onboarding Screen — 3-slide value proposition carousel.
/// Showcases Nexora's core features with illustrations, smooth
/// page indicators, and a "Get Started" CTA.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      icon: Icons.psychology_rounded,
      title: 'Adaptive Learning',
      subtitle: 'AI that understands you',
      description:
          'Nexora adapts to your unique learning style, pace, and knowledge gaps — delivering content that\'s always at your optimal challenge level.',
      accentColor: AppColors.primary,
      secondaryIcon: Icons.auto_graph_rounded,
    ),
    _OnboardingSlide(
      icon: Icons.smart_toy_rounded,
      title: 'AI Tutor 24/7',
      subtitle: 'Never study alone',
      description:
          'Ask questions anytime. Your personal AI tutor explains concepts in multiple ways until you truly understand — no judgment, just support.',
      accentColor: AppColors.primary,
      secondaryIcon: Icons.chat_rounded,
    ),
    _OnboardingSlide(
      icon: Icons.insights_rounded,
      title: 'Track & Predict',
      subtitle: 'See your growth in real-time',
      description:
          'Visualise your mastery across subjects, track streaks, earn badges, and let AI predict your performance to keep you on track.',
      accentColor: AppColors.primary,
      secondaryIcon: Icons.emoji_events_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToAuth();
    }
  }

  void _navigateToAuth() {
    Navigator.of(context).pushReplacementNamed(AppRouter.auth);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // ── Skip button ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: _navigateToAuth,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'Skip',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Page View ──
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  return _buildSlide(_slides[index], index);
                },
              ),
            ),

            // ── Bottom section ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: Column(
                children: [
                  // Page indicator
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: _slides.length,
                    effect: ExpandingDotsEffect(
                      dotWidth: 8,
                      dotHeight: 8,
                      activeDotColor: AppColors.primary,
                      dotColor: AppColors.surfaceVariant,
                      expansionFactor: 3,
                      spacing: 6,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // CTA Button
                  NexoraButton(
                    label: _currentPage == _slides.length - 1
                        ? 'Get Started'
                        : 'Next',
                    onPressed: _onNext,
                    icon: _currentPage == _slides.length - 1
                        ? Icons.arrow_forward_rounded
                        : null,
                  )
                      .animate(
                        key: ValueKey(_currentPage),
                      )
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.1, end: 0),

                  if (_currentPage < _slides.length - 1) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _navigateToAuth,
                      child: Text(
                        'or Get Started now',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.onSurfaceDim,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.onSurfaceDim,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide(_OnboardingSlide slide, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(flex: 1),

          // ── Illustration area ──
          Stack(
            alignment: Alignment.center,
            children: [
              // Background glow
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      slide.accentColor.withValues(alpha: 0.15),
                      slide.accentColor.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),

              // Orbiting secondary icon
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(seconds: 4),
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(
                      70 * _cos(value * 2 * 3.14159),
                      70 * _sin(value * 2 * 3.14159),
                    ),
                    child: child,
                  );
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: slide.accentColor.withValues(alpha: 0.2),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Icon(
                    slide.secondaryIcon,
                    color: slide.accentColor,
                    size: 22,
                  ),
                ),
              ),

              // Main icon container
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      slide.accentColor,
                      slide.accentColor.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: slide.accentColor.withValues(alpha: 0.3),
                      blurRadius: 30,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  slide.icon,
                  color: AppColors.onPrimary,
                  size: 56,
                ),
              )
                  .animate(key: ValueKey('icon_$index'))
                  .scale(
                    begin: const Offset(0.6, 0.6),
                    end: const Offset(1.0, 1.0),
                    duration: 500.ms,
                    curve: Curves.elasticOut,
                  )
                  .fadeIn(duration: 300.ms),
            ],
          ),

          const Spacer(flex: 1),

          // ── Text Content ──
          Text(
            slide.subtitle,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.primary,
              letterSpacing: 1.2,
            ),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('sub_$index'), delay: 100.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.2, end: 0),

          const SizedBox(height: 12),

          Text(
            slide.title,
            style: AppTypography.h1.copyWith(fontSize: 30),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('title_$index'), delay: 200.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.2, end: 0),

          const SizedBox(height: 16),

          Text(
            slide.description,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.onSurfaceVariant,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('desc_$index'), delay: 300.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.2, end: 0),

          const Spacer(flex: 2),
        ],
      ),
    );
  }

  // Simple math helpers for orbit animation
  double _sin(double x) => _taylorSin(x);
  double _cos(double x) => _taylorSin(x + 3.14159 / 2);

  double _taylorSin(double x) {
    // Normalize x to [-pi, pi]
    while (x > 3.14159) {
      x -= 2 * 3.14159;
    }
    while (x < -3.14159) {
      x += 2 * 3.14159;
    }
    double x2 = x * x;
    return x * (1 - x2 / 6 * (1 - x2 / 20 * (1 - x2 / 42)));
  }
}

class _OnboardingSlide {
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final Color accentColor;
  final IconData secondaryIcon;

  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.accentColor,
    required this.secondaryIcon,
  });
}
