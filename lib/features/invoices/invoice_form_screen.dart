import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/models/invoice.dart';
import '../../core/models/line_item.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';
import '../../core/widgets/image_grid_picker.dart';
import '../../core/widgets/line_items_editor.dart';

class InvoiceFormScreen extends ConsumerStatefulWidget {
  const InvoiceFormScreen({super.key, this.invoiceId, this.customerId, this.carId});
  final String? invoiceId;
  final String? customerId;
  final String? carId;

  @override
  ConsumerState<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends ConsumerState<InvoiceFormScreen> {
  bool get isEdit => widget.invoiceId != null;

  DateTime _date = DateTime.now();
  DateTime? _dueDate;
  DateTime? _deliveryDate;
  List<String> _jobTypes = [];
  List<String> _subtypes = [];
  List<LineItem> _items = [];
  List<ImageItem> _images = [];
  final _discount = TextEditingController(text: '0');
  final _tax = TextEditingController(text: '0');
  final _mileage = TextEditingController();
  final _warranty = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    for (final c in [_discount, _tax, _mileage, _warranty, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _loadFrom(Invoice inv) {
    if (_loaded) return;
    _date = inv.date;
    _dueDate = inv.dueDate;
    _deliveryDate = inv.deliveryDate;
    _jobTypes = [...inv.jobTypes];
    _subtypes = [...inv.subtypes];
    _items = [...inv.items];
    _images = [...inv.images];
    _discount.text = inv.discountAmount == 0 ? '0' : inv.discountAmount.toStringAsFixed(0);
    _tax.text = inv.taxAmount == 0 ? '0' : inv.taxAmount.toStringAsFixed(0);
    _mileage.text = inv.finalMileage == 0 ? '' : inv.finalMileage.toString();
    _warranty.text = inv.warranty;
    _notes.text = inv.notes;
    _loaded = true;
  }

  void _toggleJobType(String name) {
    setState(() {
      if (_jobTypes.contains(name)) {
        _jobTypes.remove(name);
        _subtypes.removeWhere((s) => s.startsWith('$name / '));
      } else {
        _jobTypes.add(name);
      }
    });
  }

  void _toggleSubtype(String label) {
    setState(() {
      if (_subtypes.contains(label)) {
        _subtypes.remove(label);
      } else {
        _subtypes.add(label);
      }
    });
  }

  Future<void> _submit(String customerId, String carId) async {
    if (_jobTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick at least one job type')));
      return;
    }
    setState(() => _saving = true);
    try {
      final inv = Invoice(
        id: widget.invoiceId ?? '',
        number: '',
        date: _date,
        dueDate: _dueDate,
        customerId: customerId,
        carId: carId,
        jobTypes: _jobTypes,
        subtypes: _subtypes,
        notes: _notes.text,
        items: _items,
        images: _images,
        discountAmount: double.tryParse(_discount.text) ?? 0,
        taxAmount: double.tryParse(_tax.text) ?? 0,
        deliveryDate: _deliveryDate,
        finalMileage: int.tryParse(_mileage.text) ?? 0,
        warranty: _warranty.text,
      );
      final api = ref.read(invoicesApiProvider);
      final saved = isEdit ? await api.update(widget.invoiceId!, inv) : await api.create(inv);
      ref.invalidate(invoicesListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Invoice ${saved.number} saved')));
        context.go('/invoices/${saved.id}');
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobTypesAsync = ref.watch(jobTypesListProvider);
    final totals = calcTotals(_items, double.tryParse(_discount.text) ?? 0, double.tryParse(_tax.text) ?? 0);

    Widget body(String customerId, String carId) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Job Types', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  jobTypesAsync.when(
                    loading: () => const SizedBox(height: 24, child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))),
                    error: (e, _) => Text('$e', style: const TextStyle(color: AppColors.danger)),
                    data: (types) => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final t in types) _chip(t.name, _jobTypes.contains(t.name), () => _toggleJobType(t.name))],
                    ),
                  ),
                  if (_jobTypes.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('Sub-types', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    jobTypesAsync.when(
                      loading: () => const SizedBox(),
                      error: (e, _) => const SizedBox(),
                      data: (types) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final t in types.where((t) => _jobTypes.contains(t.name)))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [for (final s in t.subtypes) _chip('${t.name} / $s', _subtypes.contains('${t.name} / $s'), () => _toggleSubtype('${t.name} / $s'), small: true)],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _DatePickerField(label: 'Date', value: _date, onChanged: (d) => setState(() => _date = d)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _DatePickerField(label: 'Due Date', value: _dueDate, onChanged: (d) => setState(() => _dueDate = d))),
                    const SizedBox(width: 10),
                    Expanded(child: _DatePickerField(label: 'Delivery Date', value: _deliveryDate, onChanged: (d) => setState(() => _deliveryDate = d))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: GlassTextField(controller: _mileage, label: 'Final Mileage', keyboardType: TextInputType.number)),
                    const SizedBox(width: 10),
                    Expanded(child: GlassTextField(controller: _warranty, label: 'Warranty Note')),
                  ]),
                  const SizedBox(height: 10),
                  GlassTextField(controller: _notes, label: 'Notes', maxLines: 2),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(child: LineItemsEditor(items: _items, onChanged: (v) => setState(() => _items = v))),
            const SizedBox(height: 16),
            GlassCard(child: ImageGridPicker(images: _images, onChanged: (v) => setState(() => _images = v))),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Totals', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 10),
                  _totalRow('Subtotal', pkr(totals.subtotal)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: GlassTextField(controller: _discount, label: 'Discount (Rs)', keyboardType: TextInputType.number, onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 10),
                    Expanded(child: GlassTextField(controller: _tax, label: 'Tax (Rs)', keyboardType: TextInputType.number, onChanged: (_) => setState(() {}))),
                  ]),
                  const Divider(height: 24, color: Colors.white12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Grand Total', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                      Text(pkr(totals.grand), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800, fontSize: 20)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GlassButton(label: isEdit ? 'Save Changes' : 'Save Invoice', icon: Icons.check, loading: _saving, expand: true, onPressed: _saving ? null : () => _submit(customerId, carId)),
          ],
        ),
      );
    }

    if (isEdit) {
      final invoicesAsync = ref.watch(invoicesListProvider);
      return Scaffold(
        appBar: const GlassAppBar(title: 'Edit Invoice'),
        body: GlassBackground(
          child: SafeArea(
            child: invoicesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
              error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.textSecondary))),
              data: (all) {
                Invoice? found;
                for (final inv in all) {
                  if (inv.id == widget.invoiceId) found = inv;
                }
                if (found == null) return const Center(child: Text('Invoice not found.', style: TextStyle(color: AppColors.textSecondary)));
                _loadFrom(found);
                return body(found.customerId, found.carId);
              },
            ),
          ),
        ),
      );
    }

    if (widget.customerId == null || widget.carId == null) {
      return Scaffold(
        appBar: const GlassAppBar(title: 'New Invoice'),
        body: const GlassBackground(child: Center(child: Text('Start from New Job to pick a customer and vehicle.', style: TextStyle(color: AppColors.textSecondary)))),
      );
    }

    return Scaffold(
      appBar: const GlassAppBar(title: 'New Invoice'),
      body: GlassBackground(child: SafeArea(child: body(widget.customerId!, widget.carId!))),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap, {bool small = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 12, vertical: small ? 5 : 7),
        decoration: BoxDecoration(
          color: active ? AppColors.orange.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.orange : Colors.white.withValues(alpha: 0.12)),
        ),
        child: Text(label, style: TextStyle(color: active ? AppColors.orange : AppColors.textSecondary, fontSize: small ? 11 : 12, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _totalRow(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        ],
      );
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({required this.label, required this.value, required this.onChanged});
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: value ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked != null) onChanged(picked);
      },
      child: AbsorbPointer(
        child: GlassTextField(
          label: label,
          hint: value != null ? fmtDate(value!) : 'Tap to set',
          controller: TextEditingController(text: value != null ? fmtDate(value!) : ''),
          prefixIcon: Icons.calendar_today_outlined,
        ),
      ),
    );
  }
}
