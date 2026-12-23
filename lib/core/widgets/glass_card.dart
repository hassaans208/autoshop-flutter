import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/glass_tokens.dart';

/// The one card used everywhere: list rows, stat tiles, form sections.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.borderRadius,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double? borderRadius;

  /// Optional accent tint (e.g. a status color) blended subtly into the fill.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<GlassTokens>() ?? GlassTokens.standard;
    final radius = borderRadius ?? tokens.radius;

    final fill = tint != null
        ? Color.alphaBlend(tint!.withValues(alpha: 0.18), Colors.white.withValues(alpha: tokens.fillOpacity))
        : Colors.white.withValues(alpha: tokens.fillOpacity);

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: tokens.blurSigma, sigmaY: tokens.blurSigma),
          child: Material(
            color: fill,
            child: InkWell(
              onTap: onTap,
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: tokens.borderOpacity),
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
