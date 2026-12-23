import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/reports_api.dart';
import '../../core/providers/api_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';

final _revenueProvider = FutureProvider.autoDispose((ref) => ref.watch(reportsApiProvider).revenue(groupBy: 'day'));
final _topCustomersProvider = FutureProvider.autoDispose((ref) => ref.watch(reportsApiProvider).topCustomers());
final _mechanicPerfProvider = FutureProvider.autoDispose((ref) => ref.watch(reportsApiProvider).mechanicPerformance());

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final revenueAsync = ref.watch(_revenueProvider);
    final topCustomersAsync = ref.watch(_topCustomersProvider);
    final mechanicAsync = ref.watch(_mechanicPerfProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Reports'),
      body: GlassBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.orange,
            onRefresh: () async {
              ref.invalidate(_revenueProvider);
              ref.invalidate(_topCustomersProvider);
              ref.invalidate(_mechanicPerfProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Revenue', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 14),
                      revenueAsync.when(
                        loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
                        error: (e, _) => Text('$e', style: const TextStyle(color: AppColors.danger)),
                        data: (r) => _RevenueChart(report: r),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Top Customers', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 10),
                      topCustomersAsync.when(
                        loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
                        error: (e, _) => Text('$e', style: const TextStyle(color: AppColors.danger)),
                        data: (rows) {
                          if (rows.isEmpty) return const Text('No data yet.', style: TextStyle(color: AppColors.textSecondary));
                          return Column(
                            children: [
                              for (final row in rows.take(10))
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Expanded(child: Text(row.name, style: const TextStyle(color: AppColors.textPrimary))),
                                      Text('${row.invoices} inv', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                                      const SizedBox(width: 10),
                                      Text(pkr(row.revenue), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Mechanic Performance', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 10),
                      mechanicAsync.when(
                        loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
                        error: (e, _) => Text('$e', style: const TextStyle(color: AppColors.danger)),
                        data: (rows) {
                          if (rows.isEmpty) return const Text('No data yet.', style: TextStyle(color: AppColors.textSecondary));
                          return Column(
                            children: [
                              for (final row in rows)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Expanded(child: Text(row.name, style: const TextStyle(color: AppColors.textPrimary))),
                                      Text('${row.jobs} jobs', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                                      const SizedBox(width: 10),
                                      Text(pkr(row.revenue), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RevenueChart extends StatelessWidget {
  const _RevenueChart({required this.report});
  final RevenueReport report;

  @override
  Widget build(BuildContext context) {
    if (report.series.isEmpty) {
      return const SizedBox(height: 160, child: Center(child: Text('No revenue data yet.', style: TextStyle(color: AppColors.textSecondary))));
    }
    final sorted = [...report.series]..sort((a, b) => a.bucket.compareTo(b.bucket));
    final maxY = sorted.map((e) => e.revenue).fold<double>(0, (p, e) => e > p ? e : p);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 160,
          child: BarChart(
            BarChartData(
              maxY: maxY <= 0 ? 10 : maxY * 1.2,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              barGroups: [
                for (var i = 0; i < sorted.length; i++)
                  BarChartGroupData(x: i, barRods: [
                    BarChartRodData(toY: sorted[i].revenue, color: AppColors.orange, width: 10, borderRadius: BorderRadius.circular(4)),
                  ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stat('Revenue', pkr(report.totalRevenue)),
            _stat('Paid', pkr(report.totalPaid)),
            _stat('Outstanding', pkr(report.outstanding)),
          ],
        ),
      ],
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      );
}
