import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/models/staff.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';
import '../../core/widgets/status_badge.dart';

class VendorsScreen extends ConsumerWidget {
  const VendorsScreen({super.key});

  void _openForm(BuildContext context, WidgetRef ref, [Vendor? existing]) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _VendorForm(existing: existing),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorsAsync = ref.watch(vendorsListProvider);
    return Scaffold(
      appBar: GlassAppBar(
        title: 'Vendors',
        actions: [IconButton(onPressed: () => _openForm(context, ref), icon: const Icon(Icons.add_circle, color: AppColors.orange))],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<Vendor>>(
            value: vendorsAsync,
            onRetry: () => ref.invalidate(vendorsListProvider),
            data: (vendors) {
              if (vendors.isEmpty) {
                return const Center(child: Text('No vendors yet.', style: TextStyle(color: AppColors.textSecondary)));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: vendors.length,
                itemBuilder: (context, i) {
                  final v = vendors[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: () => _openForm(context, ref, v),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(v.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                if (v.phone.isNotEmpty) Text(v.phone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                              ],
                            ),
                          ),
                          StatusBadge(label: v.kind, color: v.kind == 'company' ? AppColors.info : AppColors.orange),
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

class _VendorForm extends ConsumerStatefulWidget {
  const _VendorForm({this.existing});
  final Vendor? existing;

  @override
  ConsumerState<_VendorForm> createState() => _VendorFormState();
}

class _VendorFormState extends ConsumerState<_VendorForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _phone = TextEditingController(text: widget.existing?.phone ?? '');
  late final _email = TextEditingController(text: widget.existing?.email ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _kind = widget.existing?.kind ?? 'vendor';
  bool _saving = false;

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required')));
      return;
    }
    setState(() => _saving = true);
    final vendor = Vendor(id: widget.existing?.id ?? '', name: _name.text.trim(), kind: _kind, phone: _phone.text.trim(), email: _email.text.trim(), notes: _notes.text.trim());
    try {
      if (widget.existing != null) {
        await ref.read(vendorsApiProvider).update(widget.existing!.id, vendor);
      } else {
        await ref.read(vendorsApiProvider).create(vendor);
      }
      ref.invalidate(vendorsListProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    try {
      await ref.read(vendorsApiProvider).remove(widget.existing!.id);
      ref.invalidate(vendorsListProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GlassCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.existing != null ? 'Edit Vendor' : 'New Vendor', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 14),
                Row(children: [
                  _kindChip('vendor', 'Vendor'),
                  const SizedBox(width: 8),
                  _kindChip('company', 'Company'),
                ]),
                const SizedBox(height: 12),
                GlassTextField(controller: _name, label: 'Name *'),
                const SizedBox(height: 10),
                GlassTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone),
                const SizedBox(height: 10),
                GlassTextField(controller: _email, label: 'Email'),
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

  Widget _kindChip(String value, String label) {
    final active = _kind == value;
    return GestureDetector(
      onTap: () => setState(() => _kind = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.orange.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.orange : Colors.white.withValues(alpha: 0.12)),
        ),
        child: Text(label, style: TextStyle(color: active ? AppColors.orange : AppColors.textSecondary, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
