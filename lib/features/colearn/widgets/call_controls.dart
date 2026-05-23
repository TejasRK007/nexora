import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Row of circular control buttons for the call screen.
class CallControls extends StatelessWidget {
  final bool isMuted;
  final bool isCameraOn;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleCamera;
  final VoidCallback onSwitchCamera;
  final VoidCallback onEndCall;

  const CallControls({
    super.key,
    required this.isMuted,
    required this.isCameraOn,
    required this.onToggleMute,
    required this.onToggleCamera,
    required this.onSwitchCamera,
    required this.onEndCall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ControlButton(
              icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: isMuted ? 'Unmute' : 'Mute',
              isActive: !isMuted,
              onTap: onToggleMute,
            ),
            _ControlButton(
              icon: isCameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
              label: isCameraOn ? 'Cam On' : 'Cam Off',
              isActive: isCameraOn,
              onTap: onToggleCamera,
            ),
            _ControlButton(
              icon: Icons.cameraswitch_rounded,
              label: 'Flip',
              isActive: true,
              onTap: onSwitchCamera,
            ),
            _ControlButton(
              icon: Icons.call_end_rounded,
              label: 'End',
              isActive: false,
              isDestructive: true,
              onTap: onEndCall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool isDestructive;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.isActive,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDestructive
        ? AppColors.error
        : isActive
            ? Colors.white.withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.1);
    final iconColor = isDestructive
        ? Colors.white
        : isActive
            ? Colors.white
            : Colors.white.withValues(alpha: 0.5);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
