import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/models/invoice.dart';
import '../../core/models/user.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';
import '../../core/widgets/status_badge.dart';

const _paymentMethods = ['Cash', 'Bank Transfer', 'Cheque', 'Card', 'Split'];

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  const InvoiceDetailScreen({super.key, required this.invoiceId});
  final String invoiceId;

  @override
  ConsumerState<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.navyMid,
        title: const Text('Delete invoice?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(invoicesApiProvider).remove(widget.invoiceId);
                ref.invalidate(invoicesListProvider);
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

  void _showAddPayment(Invoice inv) {
    final amountCtrl = TextEditingController(text: inv.balance > 0 ? inv.balance.toStringAsFixed(0) : '');
    final noteCtrl = TextEditingController();
    String method = _paymentMethods.first;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 16),
          child: SafeArea(
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Add Payment', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 14),
                  GlassTextField(controller: amountCtrl, label: 'Amount', keyboardType: TextInputType.number),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final m in _paymentMethods)
                        ChoiceChip(
                          label: Text(m),
                          selected: method == m,
                          onSelected: (_) => setSheetState(() => method = m),
                          selectedColor: AppColors.orange,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          labelStyle: TextStyle(color: method == m ? AppColors.navyDark : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                          side: BorderSide.none,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GlassTextField(controller: noteCtrl, label: 'Note (optional)'),
                  const SizedBox(height: 16),
                  GlassButton(
                    label: 'Save Payment',
                    expand: true,
                    loading: saving,
                    onPressed: saving
                        ? null
                        : () async {
                            final amount = double.tryParse(amountCtrl.text);
                            if (amount == null || amount <= 0) {
                              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Enter a valid amount')));
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              await ref.read(invoicesApiProvider).addPayment(inv.id, date: DateTime.now(), amount: amount, method: method, note: noteCtrl.text);
                              ref.invalidate(invoicesListProvider);
                              if (ctx.mounted) Navigator.pop(ctx);
                            } on ApiException catch (e) {
                              setSheetState(() => saving = false);
                              if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                            }
                          },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesListProvider);
    final carsAsync = ref.watch(carsListProvider);
    final customersAsync = ref.watch(customersListProvider);
    final user = ref.watch(authControllerProvider).value;
    final canManagePayments = user != null && (user.role == Roles.owner || user.role == Roles.manager);
    final canDelete = canManagePayments;
    final canEdit = user != null && (user.role == Roles.owner || user.role == Roles.manager || user.role == Roles.receptionist);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Invoice'),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<Invoice>>(
            value: invoicesAsync,
            onRetry: () => ref.invalidate(invoicesListProvider),
            data: (all) {
              final inv = all.firstWhereOrNull((x) => x.id == widget.invoiceId);
              if (inv == null) return const Center(child: Text('Invoice not found.', style: TextStyle(color: AppColors.textSecondary)));
              final car = (carsAsync.value ?? []).firstWhereOrNull((c) => c.id == inv.carId);
              final cust = (customersAsync.value ?? []).firstWhereOrNull((c) => c.id == inv.customerId);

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
                            Text(inv.number, style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
                            StatusBadge(label: inv.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${car?.plate ?? ''} · ${car?.company ?? ''} ${car?.model ?? ''}'.trim(), style: const TextStyle(color: AppColors.textSecondary)),
                        Text(cust?.name ?? '', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        Text(fmtDate(inv.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        const SizedBox(height: 14),
                        if (canEdit || canDelete)
                          Row(children: [
                            if (canEdit) ...[
                              GlassButton(label: 'Edit', icon: Icons.edit_outlined, variant: GlassButtonVariant.glass, onPressed: () => context.push('/invoices/${inv.id}/edit')),
                              if (canDelete) const SizedBox(width: 10),
                            ],
                            if (canDelete) GlassButton(label: 'Delete', icon: Icons.delete_outline, variant: GlassButtonVariant.danger, onPressed: _confirmDelete),
                          ]),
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
                        if (inv.items.isEmpty) const Text('No items.', style: TextStyle(color: AppColors.textSecondary)),
                        for (final it in inv.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(children: [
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
                            ]),
                          ),
                        const Divider(color: Colors.white12),
                        _totalRow('Subtotal', pkr(inv.subtotal)),
                        if (inv.discountAmount > 0) _totalRow('Discount', '- ${pkr(inv.discountAmount)}'),
                        if (inv.tax > 0) _totalRow('Tax', pkr(inv.tax)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Grand Total', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                            Text(pkr(inv.grand), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800, fontSize: 18)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Payments', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                            GlassButton(label: 'Add', icon: Icons.add, variant: GlassButtonVariant.glass, onPressed: () => _showAddPayment(inv)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (inv.payments.isEmpty) const Text('No payments yet.', style: TextStyle(color: AppColors.textSecondary)),
                        for (final p in inv.payments)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.method, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                      Text(fmtDate(p.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Text(pkr(p.amount), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                                if (canManagePayments)
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                                    onPressed: () async {
                                      try {
                                        await ref.read(invoicesApiProvider).deletePayment(inv.id, p.id);
                                        ref.invalidate(invoicesListProvider);
                                      } on ApiException catch (e) {
                                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ),
                        const Divider(color: Colors.white12),
                        _totalRow('Paid', pkr(inv.paid)),
                        _totalRow('Balance', pkr(inv.balance), highlight: inv.balance > 0),
                      ],
                    ),
                  ),
                  if (inv.images.isNotEmpty) ...[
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
                            itemCount: inv.images.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
                            itemBuilder: (context, i) {
                              final img = inv.images[i];
                              return ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(base64Decode(img.dataUrl.split(',').last), fit: BoxFit.cover));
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

  Widget _totalRow(String label, String value, {bool highlight = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text(value, style: TextStyle(color: highlight ? AppColors.danger : AppColors.textPrimary, fontSize: 13, fontWeight: highlight ? FontWeight.w700 : FontWeight.normal)),
          ],
        ),
      );
}
