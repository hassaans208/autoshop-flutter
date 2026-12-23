import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/estimate.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';
import '../../core/widgets/status_badge.dart';

const _statusFilters = ['All', 'Draft', 'Sent', 'Approved', 'Rejected', 'Converted'];

class EstimatesListScreen extends ConsumerStatefulWidget {
  const EstimatesListScreen({super.key});
  @override
  ConsumerState<EstimatesListScreen> createState() => _EstimatesListScreenState();
}

class _EstimatesListScreenState extends ConsumerState<EstimatesListScreen> {
  String _q = '';
  String _status = 'All';

  @override
  Widget build(BuildContext context) {
    final estimatesAsync = ref.watch(estimatesListProvider);
    final carsAsync = ref.watch(carsListProvider);
    final customersAsync = ref.watch(customersListProvider);

    return Scaffold(
      appBar: GlassAppBar(
        title: 'Estimates',
        actions: [IconButton(onPressed: () => context.go('/new-job'), icon: const Icon(Icons.add_circle, color: AppColors.orange))],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: GlassTextField(hint: 'Search number or plate...', prefixIcon: Icons.search, onChanged: (v) => setState(() => _q = v)),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final s in _statusFilters)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(s),
                          selected: _status == s,
                          onSelected: (_) => setState(() => _status = s),
                          selectedColor: AppColors.orange,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          labelStyle: TextStyle(color: _status == s ? AppColors.navyDark : AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 12),
                          side: BorderSide.none,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: AsyncView<List<Estimate>>(
                  value: estimatesAsync,
                  onRetry: () => ref.invalidate(estimatesListProvider),
                  data: (all) {
                    final cars = carsAsync.value ?? [];
                    final customers = customersAsync.value ?? [];
                    var list = [...all]..sort((a, b) => b.date.compareTo(a.date));
                    if (_status != 'All') list = list.where((e) => e.status == _status).toList();
                    if (_q.isNotEmpty) {
                      list = list.where((e) {
                        final car = cars.firstWhereOrNull((c) => c.id == e.carId);
                        final hay = '${e.number} ${car?.plate ?? ''}'.toLowerCase();
                        return hay.contains(_q.toLowerCase());
                      }).toList();
                    }
                    if (list.isEmpty) {
                      return const Center(child: Text('No estimates found.', style: TextStyle(color: AppColors.textSecondary)));
                    }
                    return RefreshIndicator(
                      color: AppColors.orange,
                      onRefresh: () async => ref.invalidate(estimatesListProvider),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final e = list[i];
                          final car = cars.firstWhereOrNull((c) => c.id == e.carId);
                          final cust = customers.firstWhereOrNull((c) => c.id == e.customerId);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              onTap: () => context.push('/estimates/${e.id}'),
                              child: Row(
                                children: [
                                  const Icon(Icons.description_outlined, color: AppColors.info, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          Text(e.number, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                                          const SizedBox(width: 8),
                                          StatusBadge(label: e.status),
                                        ]),
                                        Text('${car?.plate ?? ''} · ${cust?.name ?? ''}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Text(pkr(e.grand), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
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
