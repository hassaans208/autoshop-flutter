import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late String _role = widget.existing?.role ?? Roles.mechanic;
  late bool _active = widget.existing?.active ?? true;
  bool _saving = false;

  bool get isEdit => widget.existing != null;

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
