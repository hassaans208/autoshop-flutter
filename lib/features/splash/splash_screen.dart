import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_background.dart';

/// Brief in-app splash shown between the native Android splash and the
/// first real screen (login or dashboard), while the auth check
/// (GET /auth/me from a stored token) is still in flight. Uses the same
/// navy/orange branding as the native splash so the hand-off feels
/// intentional rather than an abrupt jump straight to the login form.
/// Shows the last-known tenant logo/name (cached from Settings) when one
/// exists, falling back to the generic Aviner branding otherwise.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branding = ref.watch(cachedBrandingProvider).value;
    final brandLogo = branding?.logo;
    final brandName = (branding?.name ?? '').trim();

    return Scaffold(
      body: GlassBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: (brandLogo != null && brandLogo.isNotEmpty)
                    ? Image.memory(base64Decode(brandLogo.split(',').last), width: 96, height: 96, fit: BoxFit.cover)
                    : Image.asset('assets/brand/mark.png', width: 96, height: 96, fit: BoxFit.cover),
              ),
              const SizedBox(height: 20),
              Text(
                brandName.isNotEmpty ? brandName : 'Autoshop by AvinerTech',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 0.3),
              ),
              const SizedBox(height: 6),
              const Text(
                'Workshop management, simplified',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.orange),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
