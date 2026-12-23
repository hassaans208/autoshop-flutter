import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/invoice.dart';
import '../../core/models/user.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_badge.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final customersAsync = ref.watch(customersListProvider);
    final carsAsync = ref.watch(carsListProvider);
    final estimatesAsync = ref.watch(estimatesListProvider);
    final invoicesAsync = ref.watch(invoicesListProvider);
    final staffAsync = ref.watch(staffListProvider);

    return Scaffold(
      appBar: GlassAppBar(
        title: 'Dashboard',
        subtitle: user?.name,
        leading: const Padding(padding: EdgeInsets.only(left: 16), child: BrandLogo()),
      ),
      body: GlassBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.orange,
            onRefresh: () async {
              ref.invalidate(customersListProvider);
              ref.invalidate(carsListProvider);
              ref.invalidate(estimatesListProvider);
              ref.invalidate(invoicesListProvider);
              ref.invalidate(staffListProvider);
            },
            child: customersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
              error: (e, _) => _ErrorBox(message: e.toString()),
              data: (customers) => carsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
                error: (e, _) => _ErrorBox(message: e.toString()),
                data: (cars) => estimatesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
                  error: (e, _) => _ErrorBox(message: e.toString()),
                  data: (estimates) => invoicesAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
                    error: (e, _) => _ErrorBox(message: e.toString()),
                    data: (invoices) => staffAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
                      error: (e, _) => _ErrorBox(message: e.toString()),
                      data: (staff) => _DashboardBody(
                        user: user,
                        customers: customers,
                        cars: cars,
                        estimates: estimates,
                        invoices: invoices,
                        staff: staff,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
        ),
      );
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.user,
    required this.customers,
    required this.cars,
    required this.estimates,
    required this.invoices,
    required this.staff,
  });

  final AppUser? user;
  final List customers;
  final List cars;
  final List estimates;
  final List invoices;
  final List staff;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    bool isToday(DateTime d) => d.year == now.year && d.month == now.month && d.day == now.day;
    final monthStart = DateTime(now.year, now.month, 1);

    final todayInvoices = invoices.where((i) => isToday(i.date)).toList();
    final todayEstimates = estimates.where((e) => isToday(e.date)).toList();
    final todayCars = cars.where((c) => c.createdAt != null && isToday(c.createdAt)).toList();
    final monthInvoices = invoices.where((i) => !i.date.isBefore(monthStart)).toList();

    double sumPayments(Iterable list) => list.fold<double>(0, (s, inv) => s + inv.paid);
    final revenueToday = sumPayments(todayInvoices);
    final revenueMonth = sumPayments(monthInvoices);
    final outstanding = invoices.fold<double>(0, (s, inv) => s + (inv.balance > 0 ? inv.balance : 0));

    final activeStaff = staff.where((s) => s.active == true).toList();
    final salaryObligation = activeStaff.fold<double>(0, (s, m) => s + (m.salary as double));
    final remaining = (salaryObligation - revenueMonth) > 0 ? salaryObligation - revenueMonth : 0.0;
    double partsAndMaterialCost(Invoice inv) =>
        inv.items.fold<double>(0, (s, it) => s + it.purchasePrice * it.qty + it.materialPrice);
    final monthlyCost = monthInvoices.fold<double>(0, (s, inv) => s + partsAndMaterialCost(inv));
    final profit = revenueMonth - salaryObligation - monthlyCost;

    if (user?.role == Roles.mechanic) {
      final mine = [
        ...estimates.where((e) => e.mechanicId == user?.id),
        ...invoices.where((i) => i.mechanicId == user?.id),
      ];
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _AiAssistantBanner(),
          const Text('My Assigned Jobs', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          if (mine.isEmpty) const GlassCard(child: Text('No jobs assigned to you.', style: TextStyle(color: AppColors.textSecondary))),
          for (final j in mine) _JobCard(job: j, cars: cars, customers: customers),
        ],
      );
    }

    final recent = [...estimates, ...invoices]..sort((a, b) => b.date.compareTo(a.date));
    final recentTop = recent.take(8).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const _AiAssistantBanner(),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            StatTile(label: 'Cars Today', value: '${todayCars.length}', icon: Icons.directions_car),
            StatTile(label: 'Estimates Today', value: '${todayEstimates.length}', icon: Icons.description_outlined),
            StatTile(label: 'Invoices Today', value: '${todayInvoices.length}', icon: Icons.receipt_long_outlined),
            StatTile(label: 'Revenue Today', value: pkr(revenueToday), icon: Icons.trending_up, highlight: true),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            StatTile(label: 'Monthly Salary Obligation', value: pkr(salaryObligation), icon: Icons.account_balance_wallet_outlined, accent: AppColors.info),
            StatTile(label: 'Revenue This Month', value: pkr(revenueMonth), icon: Icons.trending_up),
            StatTile(
              label: 'Left to Cover Salaries',
              value: pkr(remaining),
              icon: Icons.track_changes_outlined,
              accent: remaining > 0 ? AppColors.warning : AppColors.success,
            ),
            StatTile(
              label: 'Profit This Month',
              value: pkr(profit),
              icon: Icons.savings_outlined,
              accent: profit >= 0 ? AppColors.success : AppColors.danger,
            ),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(
          tint: AppColors.danger,
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.danger),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Outstanding Payments', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    Text(pkr(outstanding), style: const TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              TextButton(onPressed: () => context.push('/invoices'), child: const Text('View')),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('Recent Activity', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (recentTop.isEmpty) const GlassCard(child: Text('No activity yet.', style: TextStyle(color: AppColors.textSecondary))),
        for (final j in recentTop) _JobCard(job: j, cars: cars, customers: customers),
      ],
    );
  }
}

class _AiAssistantBanner extends ConsumerWidget {
  const _AiAssistantBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(aiAssistantEnabledProvider);
    if (!enabled) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => context.push('/assistant'),
        tint: AppColors.orange,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.orange.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.smart_toy_rounded, color: AppColors.orange),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ask AI Assistant', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                  Text('Create customers, estimates & more by chat', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job, required this.cars, required this.customers});
  final dynamic job;
  final List cars;
  final List customers;

  @override
  Widget build(BuildContext context) {
    final isInvoice = job.runtimeType.toString() == 'Invoice';
    final car = cars.cast().firstWhere((c) => c.id == job.carId, orElse: () => null);
    final customer = customers.cast().firstWhere((c) => c.id == job.customerId, orElse: () => null);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: () => context.push(isInvoice ? '/invoices/${job.id}' : '/estimates/${job.id}'),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: (isInvoice ? AppColors.orange : AppColors.info).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(isInvoice ? Icons.receipt_long : Icons.description_outlined, color: isInvoice ? AppColors.orange : AppColors.info, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(job.number ?? '', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                  Text(
                    '${car?.plate ?? ''} · ${customer?.name ?? ''}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            StatusBadge(label: job.status ?? ''),
          ],
        ),
      ),
    );
  }
}
