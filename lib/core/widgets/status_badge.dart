import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  static Color colorFor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'paid':
      case 'active':
        return AppColors.success;
      case 'rejected':
      case 'overdue':
      case 'cancelled':
        return AppColors.danger;
      case 'sent':
      case 'partial':
        return AppColors.info;
      case 'converted':
        return AppColors.orange;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? colorFor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Text(label, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
