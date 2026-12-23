import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/car.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';
import '../../core/utils/color_utils.dart';

class CarsListScreen extends ConsumerStatefulWidget {
  const CarsListScreen({super.key});
  @override
  ConsumerState<CarsListScreen> createState() => _CarsListScreenState();
}

class _CarsListScreenState extends ConsumerState<CarsListScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final carsAsync = ref.watch(carsListProvider);
    final customersAsync = ref.watch(customersListProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Vehicles'),
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: GlassTextField(hint: 'Search plate or chassis...', prefixIcon: Icons.search, onChanged: (v) => setState(() => _q = v)),
              ),
              Expanded(
                child: AsyncView<List<Car>>(
                  value: carsAsync,
                  onRetry: () => ref.invalidate(carsListProvider),
                  data: (cars) {
                    final customers = customersAsync.value ?? [];
                    final filtered = cars.where((c) {
                      if (_q.isEmpty) return true;
                      final hay = '${c.plate} ${c.chassis} ${c.company} ${c.model}'.toLowerCase();
                      return hay.contains(_q.toLowerCase());
                    }).toList();

                    if (filtered.isEmpty) {
                      return const Center(child: Text('No vehicles found.', style: TextStyle(color: AppColors.textSecondary)));
                    }

                    return RefreshIndicator(
                      color: AppColors.orange,
                      onRefresh: () async => ref.invalidate(carsListProvider),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final c = filtered[i];
                          final owner = customers.firstWhereOrNull((x) => x.id == c.customerId);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              onTap: () => context.push('/vehicles/${c.id}'),
                              child: Row(
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: hexToColor(c.color),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white24),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(c.plate, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontFamily: 'monospace', letterSpacing: 1)),
                                        Text('${c.company} ${c.model}'.trim(), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                                        Text('${c.year ?? ''} · ${owner?.name ?? ''}', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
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
