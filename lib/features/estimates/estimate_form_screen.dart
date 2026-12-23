import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/models/estimate.dart';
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

const _estimateStatuses = ['Draft', 'Sent', 'Approved', 'Rejected'];

class EstimateFormScreen extends ConsumerStatefulWidget {
  const EstimateFormScreen({super.key, this.estimateId, this.customerId, this.carId});
  final String? estimateId;
  final String? customerId;
  final String? carId;

  @override
  ConsumerState<EstimateFormScreen> createState() => _EstimateFormScreenState();
}

class _EstimateFormScreenState extends ConsumerState<EstimateFormScreen> {
  bool get isEdit => widget.estimateId != null;

  DateTime _date = DateTime.now();
  String _status = 'Draft';
  List<String> _jobTypes = [];
  List<String> _subtypes = [];
  List<LineItem> _items = [];
  List<ImageItem> _images = [];
  final _discount = TextEditingController(text: '0');
  final _tax = TextEditingController(text: '0');
  final _notes = TextEditingController();
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _discount.dispose();
    _tax.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _loadFrom(Estimate e) {
    if (_loaded) return;
    _date = e.date;
    _status = e.status;
    _jobTypes = [...e.jobTypes];
    _subtypes = [...e.subtypes];
    _items = [...e.items];
    _images = [...e.images];
    _discount.text = e.discountAmount == 0 ? '0' : e.discountAmount.toStringAsFixed(0);
    _tax.text = e.taxAmount == 0 ? '0' : e.taxAmount.toStringAsFixed(0);
    _notes.text = e.notes;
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
    final discountAmount = double.tryParse(_discount.text) ?? 0;
    final taxAmount = double.tryParse(_tax.text) ?? 0;
    try {
      final est = Estimate(
        id: widget.estimateId ?? '',
        number: '',
        date: _date,
        customerId: customerId,
        carId: carId,
        jobTypes: _jobTypes,
        subtypes: _subtypes,
        status: _status,
        notes: _notes.text,
        items: _items,
        images: _images,
        discountAmount: discountAmount,
        taxAmount: taxAmount,
      );
      final api = ref.read(estimatesApiProvider);
      final saved = isEdit ? await api.update(widget.estimateId!, est) : await api.create(est);
      ref.invalidate(estimatesListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Estimate ${saved.number} saved')));
        context.go('/estimates/${saved.id}');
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
                      children: [
                        for (final t in types) _chip(t.name, _jobTypes.contains(t.name), () => _toggleJobType(t.name)),
                      ],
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
                                children: [
                                  for (final s in t.subtypes) _chip('${t.name} / $s', _subtypes.contains('${t.name} / $s'), () => _toggleSubtype('${t.name} / $s'), small: true),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _DatePickerField(
                          label: 'Date',
                          value: _date,
                          onChanged: (d) => setState(() => _date = d),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatusField(status: _status, options: _estimateStatuses, onChanged: (s) => setState(() => _status = s)),
                      ),
                    ],
                  ),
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
            GlassButton(label: isEdit ? 'Save Changes' : 'Save Estimate', icon: Icons.check, loading: _saving, expand: true, onPressed: _saving ? null : () => _submit(customerId, carId)),
          ],
        ),
      );
    }

    if (isEdit) {
      final estimatesAsync = ref.watch(estimatesListProvider);
      return Scaffold(
        appBar: const GlassAppBar(title: 'Edit Estimate'),
        body: GlassBackground(
          child: SafeArea(
            child: estimatesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.orange)),
              error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: AppColors.textSecondary))),
              data: (all) {
                Estimate? found;
                for (final e in all) {
                  if (e.id == widget.estimateId) found = e;
                }
                if (found == null) return const Center(child: Text('Estimate not found.', style: TextStyle(color: AppColors.textSecondary)));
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
        appBar: const GlassAppBar(title: 'New Estimate'),
        body: const GlassBackground(child: Center(child: Text('Start from New Job to pick a customer and vehicle.', style: TextStyle(color: AppColors.textSecondary)))),
      );
    }

    return Scaffold(
      appBar: const GlassAppBar(title: 'New Estimate'),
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
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked != null) onChanged(DateTime(picked.year, picked.month, picked.day, value.hour, value.minute));
      },
      child: AbsorbPointer(
        child: GlassTextField(label: label, hint: fmtDate(value), controller: TextEditingController(text: fmtDate(value)), prefixIcon: Icons.calendar_today_outlined),
      ),
    );
  }
}

class _StatusField extends StatelessWidget {
  const _StatusField({required this.status, required this.options, required this.onChanged});
  final String status;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Status', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: status,
          dropdownColor: AppColors.navyMid,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.08),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          style: const TextStyle(color: AppColors.textPrimary),
          items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o))],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}
