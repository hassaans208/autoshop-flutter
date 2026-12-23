import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/customer.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';

class CustomersListScreen extends ConsumerStatefulWidget {
  const CustomersListScreen({super.key});
  @override
  ConsumerState<CustomersListScreen> createState() => _CustomersListScreenState();
}

class _CustomersListScreenState extends ConsumerState<CustomersListScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);
    final carsAsync = ref.watch(carsListProvider);
    final invoicesAsync = ref.watch(invoicesListProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Customers'),
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: GlassTextField(hint: 'Search name or phone...', prefixIcon: Icons.search, onChanged: (v) => setState(() => _q = v)),
              ),
              Expanded(
                child: AsyncView<List<Customer>>(
                  value: customersAsync,
                  onRetry: () => ref.invalidate(customersListProvider),
                  data: (customers) {
                    final cars = carsAsync.value ?? [];
                    final invoices = invoicesAsync.value ?? [];
                    final filtered = customers.where((c) => _q.isEmpty || ('${c.name} ${c.phone}'.toLowerCase().contains(_q.toLowerCase()))).toList();

                    if (filtered.isEmpty) {
                      return const Center(child: Text('No customers found.', style: TextStyle(color: AppColors.textSecondary)));
                    }

                    return RefreshIndicator(
                      color: AppColors.orange,
                      onRefresh: () async => ref.invalidate(customersListProvider),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final c = filtered[i];
                          final carCount = cars.where((x) => x.customerId == c.id).length;
                          final invCount = invoices.where((x) => x.customerId == c.id).length;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              onTap: () => context.push('/customers/${c.id}'),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: AppColors.orange.withValues(alpha: 0.15), shape: BoxShape.circle),
                                    child: Text(
                                      c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                                      style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(c.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                        Text(c.phone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                        const SizedBox(height: 4),
                                        Text('$carCount vehicle(s) · $invCount invoice(s)', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
