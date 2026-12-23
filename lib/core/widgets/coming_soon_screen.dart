import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'glass_app_bar.dart';
import 'glass_background.dart';
import 'glass_card.dart';

class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GlassAppBar(title: title),
      body: GlassBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.construction_rounded, color: AppColors.orange, size: 32),
                  const SizedBox(height: 12),
                  Text('$title — coming soon', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
