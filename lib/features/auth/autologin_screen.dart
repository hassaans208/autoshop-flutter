import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_background.dart';

/// Mirrors the web app's `/autologin/:username?PasswordHash=...` route — a
/// one-tap login link an owner can share with staff.
class AutologinScreen extends ConsumerStatefulWidget {
  const AutologinScreen({super.key, required this.email, required this.passwordHash});
  final String email;
  final String passwordHash;

  @override
  ConsumerState<AutologinScreen> createState() => _AutologinScreenState();
}

class _AutologinScreenState extends ConsumerState<AutologinScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(authControllerProvider.notifier).autologin(widget.email, widget.passwordHash);
      if (!mounted) return;
      final state = ref.read(authControllerProvider);
      if (state.hasValue && state.value != null) {
        context.go('/dashboard');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.orange),
              const SizedBox(height: 16),
              Text(
                ref.watch(authControllerProvider).hasError ? 'Autologin failed' : 'Signing in…',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
