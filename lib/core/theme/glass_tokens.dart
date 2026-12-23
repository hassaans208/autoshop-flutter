import 'package:flutter/material.dart';

/// Shared tunables for the glassmorphism look. Change values here to retune
/// the whole app's glass effect in one place.
@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  const GlassTokens({
    required this.blurSigma,
    required this.fillOpacity,
    required this.borderOpacity,
    required this.radius,
  });

  final double blurSigma;
  final double fillOpacity;
  final double borderOpacity;
  final double radius;

  static const standard = GlassTokens(
    blurSigma: 18,
    fillOpacity: 0.10,
    borderOpacity: 0.16,
    radius: 20,
  );

  @override
  GlassTokens copyWith({
    double? blurSigma,
    double? fillOpacity,
    double? borderOpacity,
    double? radius,
  }) {
    return GlassTokens(
      blurSigma: blurSigma ?? this.blurSigma,
      fillOpacity: fillOpacity ?? this.fillOpacity,
      borderOpacity: borderOpacity ?? this.borderOpacity,
      radius: radius ?? this.radius,
    );
  }

  @override
  GlassTokens lerp(ThemeExtension<GlassTokens>? other, double t) {
    if (other is! GlassTokens) return this;
    return GlassTokens(
      blurSigma: _lerpD(blurSigma, other.blurSigma, t),
      fillOpacity: _lerpD(fillOpacity, other.fillOpacity, t),
      borderOpacity: _lerpD(borderOpacity, other.borderOpacity, t),
      radius: _lerpD(radius, other.radius, t),
    );
  }

  static double _lerpD(double a, double b, double t) => a + (b - a) * t;
}
