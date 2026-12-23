import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/models/customer.dart';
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
import '../vehicles/car_form.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final String customerId;

  @override
  ConsumerState<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  bool _editing = false;
  bool _addingCar = false;
  bool _saving = false;
  late TextEditingController _name, _phone, _email, _address, _notes;
  bool _initialized = false;

  @override
  void dispose() {
    _tabs.dispose();
    if (_initialized) {
      for (final c in [_name, _phone, _email, _address, _notes]) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _initControllers(Customer c) {
    if (_initialized) return;
    _name = TextEditingController(text: c.name);
    _phone = TextEditingController(text: c.phone);
    _email = TextEditingController(text: c.email);
    _address = TextEditingController(text: c.address);
    _notes = TextEditingController(text: c.notes);
    _initialized = true;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(customersApiProvider).update(
            widget.customerId,
            Customer(id: widget.customerId, name: _name.text.trim(), phone: _phone.text.trim(), email: _email.text.trim(), address: _address.text.trim(), notes: _notes.text.trim()),
          );
      ref.invalidate(customersListProvider);
      if (mounted) setState(() => _editing = false);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);
    final user = ref.watch(authControllerProvider).value;
    final canDelete = user != null && (user.role == Roles.owner || user.role == Roles.manager);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Customer'),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<Customer>>(
            value: customersAsync,
            onRetry: () => ref.invalidate(customersListProvider),
            data: (allCustomers) {
              final customer = allCustomers.where((c) => c.id == widget.customerId).cast<Customer?>().firstWhere((c) => c != null, orElse: () => null);
              if (customer == null) {
                return const Center(child: Text('Customer not found.', style: TextStyle(color: AppColors.textSecondary)));
              }
              _initControllers(customer);

              final carsAsync = ref.watch(carsListProvider);
              final estimatesAsync = ref.watch(estimatesListProvider);
              final invoicesAsync = ref.watch(invoicesListProvider);

              final cars = (carsAsync.value ?? []).where((c) => c.customerId == customer.id).toList();
              final estimates = (estimatesAsync.value ?? []).where((e) => e.customerId == customer.id).toList();
              final invoices = (invoicesAsync.value ?? []).where((i) => i.customerId == customer.id).toList();
              final totalSpent = invoices.fold<double>(0, (s, i) => s + i.paid);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: AppColors.orange.withValues(alpha: 0.15), shape: BoxShape.circle),
                                child: Text(customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?', style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800, fontSize: 20)),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _editing
                                    ? const SizedBox()
                                    : Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(customer.name, style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                                          Text(customer.phone + (customer.email.isNotEmpty ? ' · ${customer.email}' : ''), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                        ],
                                      ),
                              ),
                              if (!_editing)
                                GlassButton(label: '', icon: Icons.edit_outlined, variant: GlassButtonVariant.glass, onPressed: () => setState(() => _editing = true)),
                            ],
                          ),
                          if (_editing) ...[
                            const SizedBox(height: 14),
                            GlassTextField(controller: _name, label: 'Name'),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _email, label: 'Email'),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _address, label: 'Address'),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _notes, label: 'Notes', maxLines: 2),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                GlassButton(label: 'Save', icon: Icons.save_outlined, loading: _saving, onPressed: _saving ? null : _save),
                                const SizedBox(width: 10),
                                GlassButton(label: 'Cancel', variant: GlassButtonVariant.glass, onPressed: () => setState(() => _editing = false)),
                              ],
                            ),
                          ] else if (customer.address.isNotEmpty || customer.notes.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            if (customer.address.isNotEmpty) Text(customer.address, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            if (customer.notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(customer.notes, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontStyle: FontStyle.italic))),
                          ],
                          const SizedBox(height: 12),
                          Wrap(spacing: 8, children: [
                            StatusBadge(label: '${cars.length} vehicle(s)', color: AppColors.info),
                            StatusBadge(label: '${invoices.length} invoice(s)', color: AppColors.info),
                            StatusBadge(label: 'Spent ${pkr(totalSpent)}', color: AppColors.success),
                          ]),
                          if (canDelete && !_editing) ...[
                            const SizedBox(height: 12),
                            GlassButton(
                              label: 'Delete Customer',
                              icon: Icons.delete_outline,
                              variant: GlassButtonVariant.danger,
                              onPressed: () => _confirmDelete(context),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TabBar(
                    controller: _tabs,
                    labelColor: AppColors.orange,
                    unselectedLabelColor: AppColors.textMuted,
                    indicatorColor: AppColors.orange,
                    tabs: [
                      Tab(text: 'Vehicles (${cars.length})'),
                      Tab(text: 'Estimates (${estimates.length})'),
                      Tab(text: 'Invoices (${invoices.length})'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _VehiclesTab(customerId: customer.id, cars: cars, adding: _addingCar, onToggleAdd: () => setState(() => _addingCar = !_addingCar)),
                        _JobsListTab(items: estimates, isInvoice: false),
                        _JobsListTab(items: invoices, isInvoice: true),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.navyMid,
        title: const Text('Delete customer?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(customersApiProvider).remove(widget.customerId);
                ref.invalidate(customersListProvider);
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
}

class _VehiclesTab extends StatelessWidget {
  const _VehiclesTab({required this.customerId, required this.cars, required this.adding, required this.onToggleAdd});
  final String customerId;
  final List cars;
  final bool adding;
  final VoidCallback onToggleAdd;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final c in cars)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              onTap: () => context.push('/vehicles/${c.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.plate, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                        Text('${c.company} ${c.model}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        if (!adding)
          GlassButton(label: 'Add Vehicle', icon: Icons.add, variant: GlassButtonVariant.glass, expand: true, onPressed: onToggleAdd)
        else
          CarForm(customerId: customerId, onCreated: (_) => onToggleAdd(), onCancel: onToggleAdd),
      ],
    );
  }
}

class _JobsListTab extends StatelessWidget {
  const _JobsListTab({required this.items, required this.isInvoice});
  final List items;
  final bool isInvoice;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(child: Text('No ${isInvoice ? "invoices" : "estimates"}.', style: const TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final j = items[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassCard(
            onTap: () => context.push('${isInvoice ? "/invoices" : "/estimates"}/${j.id}'),
            child: Row(
              children: [
                Icon(isInvoice ? Icons.receipt_long : Icons.description_outlined, color: isInvoice ? AppColors.orange : AppColors.info, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(j.number, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600))),
                StatusBadge(label: j.status),
                const SizedBox(width: 8),
                Text(pkr(j.grand), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        );
      },
    );
  }
}
