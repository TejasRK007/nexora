import 'package:flutter/material.dart';

/// Small green/grey dot overlay indicating online status.
class OnlineIndicator extends StatelessWidget {
  final bool isOnline;
  final double size;

  const OnlineIndicator({super.key, required this.isOnline, this.size = 12});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isOnline ? const Color(0xFF4CAF50) : const Color(0xFFBDBDBD),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: isOnline
            ? [BoxShadow(color: const Color(0xFF4CAF50).withValues(alpha: 0.4), blurRadius: 6)]
            : null,
      ),
    );
  }
}
