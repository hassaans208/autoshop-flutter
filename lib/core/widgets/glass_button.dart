import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/glass_tokens.dart';

enum GlassButtonVariant { primary, glass, danger }

class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = GlassButtonVariant.primary,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GlassButtonVariant variant;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<GlassTokens>() ?? GlassTokens.standard;
    final disabled = onPressed == null || loading;

    Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        else if (icon != null)
          Icon(icon, size: 18, color: variant == GlassButtonVariant.primary ? AppColors.navyDark : AppColors.textPrimary),
        if ((icon != null || loading) && label.isNotEmpty) const SizedBox(width: 8),
        if (label.isNotEmpty)
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: variant == GlassButtonVariant.primary ? AppColors.navyDark : AppColors.textPrimary,
            ),
          ),
      ],
    );

    final radius = BorderRadius.circular(14);

    switch (variant) {
      case GlassButtonVariant.primary:
        return SizedBox(
          width: expand ? double.infinity : null,
          child: ElevatedButton(
            onPressed: disabled ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.orange,
              disabledBackgroundColor: AppColors.orange.withValues(alpha: 0.4),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              shape: RoundedRectangleBorder(borderRadius: radius),
              elevation: 0,
            ),
            child: content,
          ),
        );
      case GlassButtonVariant.danger:
        return SizedBox(
          width: expand ? double.infinity : null,
          child: ElevatedButton(
            onPressed: disabled ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger.withValues(alpha: 0.85),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              shape: RoundedRectangleBorder(borderRadius: radius),
              elevation: 0,
            ),
            child: content,
          ),
        );
      case GlassButtonVariant.glass:
        return SizedBox(
          width: expand ? double.infinity : null,
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: tokens.blurSigma, sigmaY: tokens.blurSigma),
              child: Material(
                color: Colors.white.withValues(alpha: tokens.fillOpacity),
                child: InkWell(
                  onTap: disabled ? null : onPressed,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: Colors.white.withValues(alpha: tokens.borderOpacity)),
                    ),
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        );
    }
  }
}
