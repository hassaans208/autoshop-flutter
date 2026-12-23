import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/models/staff.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';

class PartsScreen extends ConsumerWidget {
  const PartsScreen({super.key});

  void _openForm(BuildContext context, WidgetRef ref, [Part? existing]) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _PartForm(existing: existing),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partsAsync = ref.watch(partsListProvider);
    final vendorsAsync = ref.watch(vendorsListProvider);

    return Scaffold(
      appBar: GlassAppBar(
        title: 'Parts',
        actions: [IconButton(onPressed: () => _openForm(context, ref), icon: const Icon(Icons.add_circle, color: AppColors.orange))],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<Part>>(
            value: partsAsync,
            onRetry: () => ref.invalidate(partsListProvider),
            data: (parts) {
              final vendors = vendorsAsync.value ?? [];
              if (parts.isEmpty) {
                return const Center(child: Text('No parts yet.', style: TextStyle(color: AppColors.textSecondary)));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: parts.length,
                itemBuilder: (context, i) {
                  final p = parts[i];
                  final vendor = vendors.firstWhereOrNull((v) => v.id == p.vendorId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: () => _openForm(context, ref, p),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                Text(vendor?.name ?? 'No vendor', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                          Text(pkr(p.defaultSalePrice), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PartForm extends ConsumerStatefulWidget {
  const _PartForm({this.existing});
  final Part? existing;

  @override
  ConsumerState<_PartForm> createState() => _PartFormState();
}

class _PartFormState extends ConsumerState<_PartForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _purchase = TextEditingController(text: widget.existing == null || widget.existing!.defaultPurchasePrice == 0 ? '' : widget.existing!.defaultPurchasePrice.toStringAsFixed(0));
  late final _sale = TextEditingController(text: widget.existing == null || widget.existing!.defaultSalePrice == 0 ? '' : widget.existing!.defaultSalePrice.toStringAsFixed(0));
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  String? _vendorId;
  bool _saving = false;
  bool _vendorInit = false;

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required')));
      return;
    }
    setState(() => _saving = true);
    final part = Part(
      id: widget.existing?.id ?? '',
      name: _name.text.trim(),
      vendorId: _vendorId,
      defaultPurchasePrice: double.tryParse(_purchase.text) ?? 0,
      defaultSalePrice: double.tryParse(_sale.text) ?? 0,
      notes: _notes.text.trim(),
    );
    try {
      if (widget.existing != null) {
        await ref.read(partsApiProvider).update(widget.existing!.id, part);
      } else {
        await ref.read(partsApiProvider).create(part);
      }
      ref.invalidate(partsListProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    try {
      await ref.read(partsApiProvider).remove(widget.existing!.id);
      ref.invalidate(partsListProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendorsAsync = ref.watch(vendorsListProvider);
    if (!_vendorInit) {
      _vendorId = widget.existing?.vendorId;
      _vendorInit = true;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GlassCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.existing != null ? 'Edit Part' : 'New Part', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 14),
                GlassTextField(controller: _name, label: 'Name *'),
                const SizedBox(height: 10),
                vendorsAsync.when(
                  loading: () => const SizedBox(),
                  error: (e, _) => const SizedBox(),
                  data: (vendors) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Vendor', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String?>(
                        initialValue: _vendorId,
                        dropdownColor: AppColors.navyMid,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        style: const TextStyle(color: AppColors.textPrimary),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('None')),
                          for (final v in vendors) DropdownMenuItem(value: v.id, child: Text(v.name)),
                        ],
                        onChanged: (v) => setState(() => _vendorId = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: GlassTextField(controller: _purchase, label: 'Purchase Price', hint: '0', keyboardType: TextInputType.number)),
                  const SizedBox(width: 10),
                  Expanded(child: GlassTextField(controller: _sale, label: 'Sale Price', hint: '0', keyboardType: TextInputType.number)),
                ]),
                const SizedBox(height: 10),
                GlassTextField(controller: _notes, label: 'Notes', maxLines: 2),
                const SizedBox(height: 16),
                Row(children: [
                  GlassButton(label: 'Save', loading: _saving, onPressed: _saving ? null : _save),
                  if (widget.existing != null) ...[
                    const SizedBox(width: 10),
                    GlassButton(label: 'Delete', variant: GlassButtonVariant.danger, onPressed: _delete),
                  ],
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
