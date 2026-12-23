import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/models/estimate.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/status_badge.dart';

class EstimateDetailScreen extends ConsumerStatefulWidget {
  const EstimateDetailScreen({super.key, required this.estimateId});
  final String estimateId;

  @override
  ConsumerState<EstimateDetailScreen> createState() => _EstimateDetailScreenState();
}

class _EstimateDetailScreenState extends ConsumerState<EstimateDetailScreen> {
  bool _converting = false;

  Future<void> _convert() async {
    setState(() => _converting = true);
    try {
      final invoice = await ref.read(estimatesApiProvider).convert(widget.estimateId);
      ref.invalidate(estimatesListProvider);
      ref.invalidate(invoicesListProvider);
      if (mounted) context.go('/invoices/${invoice.id}');
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _converting = false);
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.navyMid,
        title: const Text('Delete estimate?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(estimatesApiProvider).remove(widget.estimateId);
                ref.invalidate(estimatesListProvider);
                if (context.mounted) context.pop();
              } on ApiException catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
              }
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estimatesAsync = ref.watch(estimatesListProvider);
    final carsAsync = ref.watch(carsListProvider);
    final customersAsync = ref.watch(customersListProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Estimate'),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<Estimate>>(
            value: estimatesAsync,
            onRetry: () => ref.invalidate(estimatesListProvider),
            data: (all) {
              final e = all.firstWhereOrNull((x) => x.id == widget.estimateId);
              if (e == null) return const Center(child: Text('Estimate not found.', style: TextStyle(color: AppColors.textSecondary)));
              final car = (carsAsync.value ?? []).firstWhereOrNull((c) => c.id == e.carId);
              final cust = (customersAsync.value ?? []).firstWhereOrNull((c) => c.id == e.customerId);
              final canConvert = e.status == 'Approved' && e.convertedInvoiceId == null;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.number, style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
                            StatusBadge(label: e.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${car?.plate ?? ''} · ${car?.company ?? ''} ${car?.model ?? ''}'.trim(), style: const TextStyle(color: AppColors.textSecondary)),
                        Text(cust?.name ?? '', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        Text(fmtDate(e.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        if (e.jobTypes.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(spacing: 6, runSpacing: 6, children: [for (final j in e.jobTypes) StatusBadge(label: j, color: AppColors.info)]),
                        ],
                        if (e.notes.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(e.notes, style: const TextStyle(color: AppColors.textSecondary, fontStyle: FontStyle.italic, fontSize: 13)),
                        ],
                        const SizedBox(height: 14),
                        Row(children: [
                          GlassButton(label: 'Edit', icon: Icons.edit_outlined, variant: GlassButtonVariant.glass, onPressed: () => context.push('/estimates/${e.id}/edit')),
                          const SizedBox(width: 10),
                          GlassButton(label: 'Delete', icon: Icons.delete_outline, variant: GlassButtonVariant.danger, onPressed: _confirmDelete),
                        ]),
                        if (canConvert) ...[
                          const SizedBox(height: 10),
                          GlassButton(label: 'Convert to Invoice', icon: Icons.sync_alt, loading: _converting, expand: true, onPressed: _converting ? null : _convert),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Items', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        if (e.items.isEmpty) const Text('No items.', style: TextStyle(color: AppColors.textSecondary)),
                        for (final it in e.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(it.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                      Text('${it.qty % 1 == 0 ? it.qty.toInt() : it.qty} × ${pkr(it.unitPrice)}', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Text(pkr(it.lineTotal), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        const Divider(color: Colors.white12),
                        _totalRow('Subtotal', pkr(e.subtotal)),
                        if (e.discountAmount > 0) _totalRow('Discount', '- ${pkr(e.discountAmount)}'),
                        if (e.tax > 0) _totalRow('Tax', pkr(e.tax)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Grand Total', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                            Text(pkr(e.grand), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800, fontSize: 18)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (e.images.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Photos', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: e.images.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
                            itemBuilder: (context, i) {
                              final img = e.images[i];
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(base64Decode(img.dataUrl.split(',').last), fit: BoxFit.cover),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
          ],
        ),
      );
}
