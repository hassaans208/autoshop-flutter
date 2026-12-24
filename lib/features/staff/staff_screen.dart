import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/api/api_client.dart';
import '../../core/models/staff.dart';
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

const _roles = [Roles.owner, Roles.manager, Roles.mechanic, Roles.receptionist, Roles.accountant];

class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  void _openForm(BuildContext context, WidgetRef ref, [StaffMember? existing]) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _StaffForm(existing: existing),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffAsync = ref.watch(staffListProvider);
    final user = ref.watch(authControllerProvider).value;
    final isOwner = user?.role == Roles.owner;

    return Scaffold(
      appBar: GlassAppBar(
        title: 'Staff',
        actions: isOwner ? [IconButton(onPressed: () => _openForm(context, ref), icon: const Icon(Icons.add_circle, color: AppColors.orange))] : null,
      ),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<StaffMember>>(
            value: staffAsync,
            onRetry: () => ref.invalidate(staffListProvider),
            data: (staff) {
              if (staff.isEmpty) {
                return const Center(child: Text('No staff yet.', style: TextStyle(color: AppColors.textSecondary)));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: staff.length,
                itemBuilder: (context, i) {
                  final s = staff[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: () => _openForm(context, ref, s),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: s.photo.isEmpty
                                ? Container(
                                    width: 40,
                                    height: 40,
                                    color: Colors.white.withValues(alpha: 0.08),
                                    child: const Icon(Icons.person_outline, color: AppColors.textSecondary),
                                  )
                                : Image.memory(base64Decode(s.photo.split(',').last), width: 40, height: 40, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                Text(s.email, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                Text(pkr(s.salary), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            StatusBadge(label: s.role, color: AppColors.info),
                            const SizedBox(height: 6),
                            StatusBadge(label: s.active ? 'Active' : 'Inactive'),
                            if (s.marketplaceOptIn) ...[
                              const SizedBox(height: 6),
                              StatusBadge(label: s.online ? 'Online' : 'Offline', color: s.online ? AppColors.success : AppColors.textMuted),
                            ],
                          ]),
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

class _StaffForm extends ConsumerStatefulWidget {
  const _StaffForm({this.existing});
  final StaffMember? existing;

  @override
  ConsumerState<_StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends ConsumerState<_StaffForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _email = TextEditingController(text: widget.existing?.email ?? '');
  late final _password = TextEditingController();
  late final _phone = TextEditingController(text: widget.existing?.phone ?? '');
  late final _salary = TextEditingController(text: widget.existing == null || widget.existing!.salary == 0 ? '' : widget.existing!.salary.toStringAsFixed(0));
  late final _designation = TextEditingController(text: widget.existing?.designation ?? '');
  late String _role = widget.existing?.role ?? Roles.mechanic;
  late bool _active = widget.existing?.active ?? true;
  late bool _marketplaceOptIn = widget.existing?.marketplaceOptIn ?? false;
  late bool _online = widget.existing?.online ?? false;
  late String _photo = widget.existing?.photo ?? '';
  bool _saving = false;
  bool _pickingPhoto = false;

  bool get isEdit => widget.existing != null;

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 512);
    if (file == null) return;
    setState(() => _pickingPhoto = true);
    try {
      final bytes = await file.readAsBytes();
      final mime = file.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      setState(() => _photo = 'data:$mime;base64,${base64Encode(bytes)}');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _email.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name and email are required')));
      return;
    }
    if (!isEdit && _password.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters')));
      return;
    }
    setState(() => _saving = true);
    try {
      if (isEdit) {
        await ref.read(staffApiProvider).update(widget.existing!.id, {
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'role': _role,
          'phone': _phone.text.trim(),
          'salary': double.tryParse(_salary.text) ?? 0,
          'active': _active,
          'designation': _designation.text.trim(),
          'marketplaceOptIn': _marketplaceOptIn,
          'online': _online,
          'photo': _photo,
          if (_password.text.trim().isNotEmpty) 'password': _password.text.trim(),
        });
      } else {
        await ref.read(staffApiProvider).create(
              email: _email.text.trim(),
              password: _password.text.trim(),
              name: _name.text.trim(),
              role: _role,
              phone: _phone.text.trim(),
              salary: double.tryParse(_salary.text) ?? 0,
            );
      }
      ref.invalidate(staffListProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    try {
      await ref.read(staffApiProvider).remove(widget.existing!.id);
      ref.invalidate(staffListProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authControllerProvider).value;
    final isOwner = currentUser?.role == Roles.owner;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GlassCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEdit ? 'Edit Staff' : 'New Staff', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 14),
                GlassTextField(controller: _name, label: 'Name *'),
                const SizedBox(height: 10),
                GlassTextField(controller: _email, label: 'Email *', keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 10),
                GlassTextField(controller: _password, label: isEdit ? 'New Password (optional)' : 'Password *', obscureText: true),
                const SizedBox(height: 10),
                GlassTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone),
                const SizedBox(height: 10),
                GlassTextField(controller: _salary, label: 'Salary', hint: '0', keyboardType: TextInputType.number),
                const SizedBox(height: 10),
                const Text('Role', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final r in _roles) _roleChip(r)]),
                if (isEdit && isOwner) ...[
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active', style: TextStyle(color: AppColors.textPrimary)),
                    value: _active,
                    activeThumbColor: AppColors.orange,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                ],
                if (isEdit && isOwner && _role == Roles.mechanic) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 56,
                          height: 56,
                          color: Colors.white.withValues(alpha: 0.08),
                          child: _photo.isEmpty
                              ? const Icon(Icons.person_outline, color: AppColors.textSecondary)
                              : Image.memory(base64Decode(_photo.split(',').last), fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: GlassButton(
                          label: _photo.isEmpty ? 'Upload Photo' : 'Change Photo',
                          icon: Icons.add_a_photo_outlined,
                          variant: GlassButtonVariant.glass,
                          loading: _pickingPhoto,
                          onPressed: _pickingPhoto ? null : _pickPhoto,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Shown to customers in the RoadsideHelp directory.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                  ),
                  const SizedBox(height: 10),
                  GlassTextField(controller: _designation, label: 'Designation', hint: 'e.g. Senior Mechanic'),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('List on RoadsideHelp directory', style: TextStyle(color: AppColors.textPrimary)),
                    subtitle: const Text('Lets stranded drivers find and call this mechanic', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    value: _marketplaceOptIn,
                    activeThumbColor: AppColors.orange,
                    onChanged: (v) => setState(() {
                      _marketplaceOptIn = v;
                      if (!v) _online = false;
                    }),
                  ),
                  if (_marketplaceOptIn)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Online now', style: TextStyle(color: AppColors.textPrimary)),
                      value: _online,
                      activeThumbColor: AppColors.orange,
                      onChanged: (v) => setState(() => _online = v),
                    ),
                ],
                const SizedBox(height: 16),
                Row(children: [
                  GlassButton(label: 'Save', loading: _saving, onPressed: _saving ? null : _save),
                  if (isEdit && isOwner) ...[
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

  Widget _roleChip(String role) {
    final active = _role == role;
    return GestureDetector(
      onTap: () => setState(() => _role = role),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.orange.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.orange : Colors.white.withValues(alpha: 0.12)),
        ),
        child: Text(role, style: TextStyle(color: active ? AppColors.orange : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
