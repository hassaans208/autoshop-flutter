import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quick_actions/quick_actions.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glass_tokens.dart';
import '../../core/widgets/glass_bottom_nav.dart';

// Branch order defined in router.dart: 0 dashboard, 1 new-job, 2 assistant,
// 3 vehicles, 4 customers, 5 more.
const _branchesWithAssistant = [0, 1, 2, 3, 4];
const _branchesWithoutAssistant = [0, 1, 3, 4, 5];
const _moreBranchIndex = 5;

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  final _quickActions = const QuickActions();
  bool? _shortcutsAppliedForAi;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _quickActions.initialize((shortcutType) {
      switch (shortcutType) {
        case 'new_job':
          context.go('/new-job');
          break;
        case 'assistant':
          context.go('/assistant');
          break;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(authControllerProvider.notifier).refresh();
    }
  }

  void _syncShortcuts(bool aiEnabled) {
    if (_shortcutsAppliedForAi == aiEnabled) return;
    _shortcutsAppliedForAi = aiEnabled;
    _quickActions.setShortcutItems([
      const ShortcutItem(type: 'new_job', localizedTitle: 'New Job', icon: 'ic_launcher'),
      if (aiEnabled) const ShortcutItem(type: 'assistant', localizedTitle: 'Ask AI', icon: 'ic_launcher'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final aiEnabled = ref.watch(aiAssistantEnabledProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncShortcuts(aiEnabled));

    final visibleBranches = aiEnabled ? _branchesWithAssistant : _branchesWithoutAssistant;
    final items = aiEnabled
        ? const [
            GlassNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Home'),
            GlassNavItem(icon: Icons.add_circle_outline, activeIcon: Icons.add_circle, label: 'New Job'),
            GlassNavItem(icon: Icons.smart_toy_outlined, activeIcon: Icons.smart_toy, label: 'AI', featured: true),
            GlassNavItem(icon: Icons.directions_car_outlined, activeIcon: Icons.directions_car, label: 'Vehicles'),
            GlassNavItem(icon: Icons.people_outline, activeIcon: Icons.people, label: 'Customers'),
          ]
        : const [
            GlassNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Home'),
            GlassNavItem(icon: Icons.add_circle_outline, activeIcon: Icons.add_circle, label: 'New Job'),
            GlassNavItem(icon: Icons.directions_car_outlined, activeIcon: Icons.directions_car, label: 'Vehicles'),
            GlassNavItem(icon: Icons.people_outline, activeIcon: Icons.people, label: 'Customers'),
            GlassNavItem(icon: Icons.menu, activeIcon: Icons.menu_open, label: 'More'),
          ];

    final visibleIndex = visibleBranches.indexOf(navigationShell.currentIndex);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          navigationShell,
          if (aiEnabled)
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 16),
                  child: _MoreCornerButton(
                    active: navigationShell.currentIndex == _moreBranchIndex,
                    onTap: () => navigationShell.goBranch(_moreBranchIndex),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: GlassBottomNav(
        currentIndex: visibleIndex < 0 ? 0 : visibleIndex,
        onTap: (i) {
          final branch = visibleBranches[i];
          navigationShell.goBranch(branch, initialLocation: branch == navigationShell.currentIndex);
        },
        items: items,
      ),
    );
  }
}

class _MoreCornerButton extends StatelessWidget {
  const _MoreCornerButton({required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<GlassTokens>() ?? GlassTokens.standard;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: tokens.fillOpacity + 0.05),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: tokens.borderOpacity)),
          ),
          child: Icon(Icons.menu_rounded, color: active ? AppColors.orange : AppColors.textMuted, size: 20),
        ),
      ),
    );
  }
}
