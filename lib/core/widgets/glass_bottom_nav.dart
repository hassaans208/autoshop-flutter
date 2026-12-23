import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/glass_tokens.dart';

class GlassNavItem {
  const GlassNavItem({required this.icon, required this.activeIcon, required this.label, this.featured = false});
  final IconData icon;
  final IconData activeIcon;
  final String label;

  /// Renders as a raised, accent-filled circular button instead of a plain
  /// tab — used for the AI assistant slot so it reads as the standout entry
  /// point rather than just another tab.
  final bool featured;
}

class GlassBottomNav extends StatelessWidget {
  const GlassBottomNav({super.key, required this.items, required this.currentIndex, required this.onTap});

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<GlassTokens>() ?? GlassTokens.standard;
    final featuredIndex = items.indexWhere((i) => i.featured);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: tokens.blurSigma, sigmaY: tokens.blurSigma),
              child: Container(
                height: 68,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: tokens.fillOpacity + 0.03),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: tokens.borderOpacity)),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: items[i].featured
                            ? const SizedBox.shrink()
                            : _NavButton(item: items[i], active: i == currentIndex, onTap: () => onTap(i)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (featuredIndex != -1)
            Positioned(
              top: -18,
              child: _FeaturedNavButton(
                item: items[featuredIndex],
                active: featuredIndex == currentIndex,
                onTap: () => onTap(featuredIndex),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.active, required this.onTap});
  final GlassNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.orange : AppColors.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(active ? item.activeIcon : item.icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(item.label, style: TextStyle(color: color, fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );
  }
}

class _FeaturedNavButton extends StatelessWidget {
  const _FeaturedNavButton({required this.item, required this.active, required this.onTap});
  final GlassNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.orange, AppColors.orange.withValues(alpha: 0.8)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2.5),
              boxShadow: [
                BoxShadow(color: AppColors.orange.withValues(alpha: active ? 0.55 : 0.4), blurRadius: 18, spreadRadius: 1, offset: const Offset(0, 4)),
              ],
            ),
            child: Icon(active ? item.activeIcon : item.icon, color: Colors.white, size: 27),
          ),
          const SizedBox(height: 2),
          Text(item.label, style: const TextStyle(color: AppColors.orange, fontSize: 10, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
