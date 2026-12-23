import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.icon, this.accent, this.highlight = false});

  final String label;
  final String value;
  final IconData? icon;
  final Color? accent;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.orange;
    return GlassCard(
      tint: highlight ? color : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
              ),
              if (icon != null) Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: highlight ? color : AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
