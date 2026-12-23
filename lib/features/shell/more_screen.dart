import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/user.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';

class _MoreEntry {
  const _MoreEntry(this.icon, this.label, this.route, {this.roles});
  final IconData icon;
  final String label;
  final String route;
  final List<String>? roles;
}

const _entries = [
  _MoreEntry(Icons.description_outlined, 'Estimates', '/estimates'),
  _MoreEntry(Icons.receipt_long_outlined, 'Invoices', '/invoices'),
  _MoreEntry(Icons.settings_suggest_outlined, 'Parts', '/parts'),
  _MoreEntry(Icons.storefront_outlined, 'Vendors', '/vendors'),
  _MoreEntry(Icons.badge_outlined, 'Staff', '/staff', roles: [Roles.owner, Roles.manager]),
  _MoreEntry(Icons.category_outlined, 'Job Types', '/job-types', roles: [Roles.owner, Roles.manager]),
  _MoreEntry(Icons.insights_outlined, 'Reports', '/reports', roles: [Roles.owner, Roles.manager, Roles.accountant]),
  _MoreEntry(Icons.tune_outlined, 'Settings', '/settings', roles: [Roles.owner]),
  _MoreEntry(Icons.info_outline, 'About', '/about'),
];

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final visible = _entries.where((e) {
      return e.roles == null || (user != null && e.roles!.contains(user.role));
    }).toList();

    return Scaffold(
      appBar: GlassAppBar(
        title: 'More',
        subtitle: user?.name,
        leading: const Padding(padding: EdgeInsets.only(left: 16), child: BrandLogo()),
      ),
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visible.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.3),
                itemBuilder: (context, i) {
                  final e = visible[i];
                  return GlassCard(
                    onTap: () => context.push(e.route),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(e.icon, color: AppColors.orange, size: 26),
                        const SizedBox(height: 10),
                        Text(e.label, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              GlassCard(
                tint: AppColors.danger,
                onTap: () => ref.read(authControllerProvider.notifier).logout(),
                child: const Row(
                  children: [
                    Icon(Icons.logout, color: AppColors.danger, size: 20),
                    SizedBox(width: 12),
                    Text('Log out', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
