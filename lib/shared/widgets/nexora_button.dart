import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Primary and secondary button variants for the Nexora design system.
enum NexoraButtonVariant { primary, secondary, outlined, ghost }

class NexoraButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final NexoraButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final double? height;

  const NexoraButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = NexoraButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: height ?? 52,
      child: _buildButton(),
    );
  }

  Widget _buildButton() {
    switch (variant) {
      case NexoraButtonVariant.primary:
        return _primaryButton();
      case NexoraButtonVariant.secondary:
        return _secondaryButton();
      case NexoraButtonVariant.outlined:
        return _outlinedButton();
      case NexoraButtonVariant.ghost:
        return _ghostButton();
    }
  }

  Widget _primaryButton() {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusMd,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
      ),
      child: _buildChild(AppColors.onPrimary),
    );
  }

  Widget _secondaryButton() {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.surfaceLight,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusMd,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
      ),
      child: _buildChild(AppColors.onSurface),
    );
  }

  Widget _outlinedButton() {
    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusMd,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
      ),
      child: _buildChild(AppColors.primary),
    );
  }

  Widget _ghostButton() {
    return TextButton(
      onPressed: isLoading ? null : onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusMd,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
      ),
      child: _buildChild(AppColors.primary),
    );
  }

  Widget _buildChild(Color color) {
    if (isLoading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(label, style: AppTypography.buttonText.copyWith(color: color)),
        ],
      );
    }

    return Text(label, style: AppTypography.buttonText.copyWith(color: color));
  }
}
