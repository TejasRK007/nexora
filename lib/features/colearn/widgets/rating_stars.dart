import 'package:flutter/material.dart';

/// Interactive star rating widget for reviews.
class RatingStars extends StatelessWidget {
  final int rating;
  final int maxRating;
  final double starSize;
  final ValueChanged<int>? onRatingChanged;
  final Color activeColor;
  final Color inactiveColor;

  const RatingStars({
    super.key,
    required this.rating,
    this.maxRating = 5,
    this.starSize = 28,
    this.onRatingChanged,
    this.activeColor = const Color(0xFFFFB300),
    this.inactiveColor = const Color(0xFFE0E0E0),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxRating, (i) {
        final filled = i < rating;
        return GestureDetector(
          onTap: onRatingChanged != null ? () => onRatingChanged!(i + 1) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              size: starSize,
              color: filled ? activeColor : inactiveColor,
            ),
          ),
        );
      }),
    );
  }
}
