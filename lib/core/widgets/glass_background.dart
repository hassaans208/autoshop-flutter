import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Full-screen dark navy gradient with soft blurred color blobs, used behind
/// every screen so glass cards have something to refract.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.navyDark, AppColors.navyMid, AppColors.navyDark],
              stops: [0, 0.55, 1],
            ),
          ),
        ),
        Positioned(
          top: -80,
          right: -60,
          child: _blob(AppColors.orange.withValues(alpha: 0.22), 260),
        ),
        Positioned(
          bottom: -100,
          left: -80,
          child: _blob(AppColors.info.withValues(alpha: 0.16), 280),
        ),
        child,
      ],
    );
  }

  Widget _blob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
