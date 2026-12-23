import 'package:flutter/material.dart';
import '../models/line_item.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import 'glass_button.dart';
import 'glass_card.dart';
import 'glass_text_field.dart';

/// Shared line-item editor used by both Estimate and Invoice forms. Each row
/// is tagged Part/Labour (affects `lineTotal` and the dashboard's parts-cost
/// tracking — see LineItem.lineTotal), with qty/unit price/discount/purchase
/// price editable inline. This consolidates the web wizard's separate
/// "Parts Purchase / Parts Sale / Labour" steps into one screen, which suits
/// a phone-sized form better while staying wire-compatible with the backend.
class LineItemsEditor extends StatelessWidget {
  const LineItemsEditor({super.key, required this.items, required this.onChanged});
  final List<LineItem> items;
  final ValueChanged<List<LineItem>> onChanged;

  void _update(int i, LineItem item) {
    final next = [...items];
    next[i] = item;
    onChanged(next);
  }

  void _remove(int i) {
    final next = [...items]..removeAt(i);
    onChanged(next);
  }

  void _add() {
    onChanged([...items, LineItem(name: '', qty: 1, unitPrice: 0, kind: 'part')]);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Items', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
            GlassButton(label: 'Add Item', icon: Icons.add, variant: GlassButtonVariant.glass, onPressed: _add),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('No items yet.', style: TextStyle(color: AppColors.textSecondary))),
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _LineItemRow(item: items[i], onChanged: (v) => _update(i, v), onRemove: () => _remove(i)),
          ),
      ],
    );
  }
}

class _LineItemRow extends StatefulWidget {
  const _LineItemRow({required this.item, required this.onChanged, required this.onRemove});
  final LineItem item;
  final ValueChanged<LineItem> onChanged;
  final VoidCallback onRemove;

  @override
  State<_LineItemRow> createState() => _LineItemRowState();
}

class _LineItemRowState extends State<_LineItemRow> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _qty = TextEditingController(text: widget.item.qty == widget.item.qty.roundToDouble() ? widget.item.qty.toInt().toString() : widget.item.qty.toString());
  late final _unitPrice = TextEditingController(text: widget.item.unitPrice == 0 ? '' : widget.item.unitPrice.toStringAsFixed(0));
  late final _discount = TextEditingController(text: widget.item.discountAmount == 0 ? '' : widget.item.discountAmount.toStringAsFixed(0));
  late final _purchase = TextEditingController(text: widget.item.purchasePrice == 0 ? '' : widget.item.purchasePrice.toStringAsFixed(0));

  @override
  void dispose() {
    for (final c in [_name, _qty, _unitPrice, _discount, _purchase]) {
      c.dispose();
    }
    super.dispose();
  }

  void _emit() {
    widget.onChanged(widget.item.copyWith(
      name: _name.text,
      qty: double.tryParse(_qty.text) ?? 1,
      unitPrice: double.tryParse(_unitPrice.text) ?? 0,
      discountAmount: double.tryParse(_discount.text) ?? 0,
      purchasePrice: double.tryParse(_purchase.text) ?? 0,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: GlassTextField(controller: _name, hint: 'Item name', onChanged: (_) => _emit())),
              IconButton(onPressed: widget.onRemove, icon: const Icon(Icons.close, color: AppColors.textMuted, size: 20)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _kindChip('Part', item.kind != 'labour'),
              const SizedBox(width: 8),
              _kindChip('Labour', item.kind == 'labour'),
            ],
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: GlassTextField(controller: _qty, label: 'Qty', keyboardType: TextInputType.number, onChanged: (_) => _emit())),
            const SizedBox(width: 8),
            Expanded(child: GlassTextField(controller: _unitPrice, label: 'Price', hint: '0', keyboardType: TextInputType.number, onChanged: (_) => _emit())),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: GlassTextField(controller: _discount, label: 'Discount', hint: '0', keyboardType: TextInputType.number, onChanged: (_) => _emit())),
            const SizedBox(width: 8),
            Expanded(child: GlassTextField(controller: _purchase, label: 'Purchase Price', hint: '0', keyboardType: TextInputType.number, onChanged: (_) => _emit())),
          ]),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: Text('Total: ${pkr(item.lineTotal)}', style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  Widget _kindChip(String label, bool active) {
    final wantKind = label == 'Labour' ? 'labour' : 'part';
    return GestureDetector(
      onTap: () => widget.onChanged(LineItem(
        id: widget.item.id,
        name: widget.item.name,
        description: widget.item.description,
        qty: widget.item.qty,
        unitPrice: widget.item.unitPrice,
        discountAmount: widget.item.discountAmount,
        purchasePrice: widget.item.purchasePrice,
        materialPrice: widget.item.materialPrice,
        servicePrice: widget.item.servicePrice,
        kind: wantKind,
      )),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.orange.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.orange : Colors.white.withValues(alpha: 0.12)),
        ),
        child: Text(label, style: TextStyle(color: active ? AppColors.orange : AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

