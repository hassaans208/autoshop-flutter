import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/models/car.dart';
import '../../core/models/customer.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';
import '../vehicles/car_form.dart';

class NewJobScreen extends ConsumerStatefulWidget {
  const NewJobScreen({super.key});
  @override
  ConsumerState<NewJobScreen> createState() => _NewJobScreenState();
}

class _NewJobScreenState extends ConsumerState<NewJobScreen> {
  int _step = 1;
  Customer? _customer;
  Car? _car;

  void _reset() => setState(() {
        _step = 1;
        _customer = null;
        _car = null;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlassAppBar(title: 'New Job'),
      body: GlassBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StepIndicator(step: _step),
                const SizedBox(height: 16),
                if (_step == 1) _CustomerStep(onPicked: (c) => setState(() { _customer = c; _step = 2; })),
                if (_step == 2 && _customer != null)
                  _VehicleStep(
                    customer: _customer!,
                    onBack: () => setState(() => _step = 1),
                    onPicked: (c) => setState(() { _car = c; _step = 3; }),
                  ),
                if (_step == 3 && _customer != null && _car != null)
                  _ActionStep(customer: _customer!, car: _car!, onBack: () => setState(() => _step = 2), onDone: _reset),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Customer', 'Vehicle', 'Action'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          CircleAvatar(
            radius: 14,
            backgroundColor: i + 1 <= step ? AppColors.orange : Colors.white.withValues(alpha: 0.1),
            child: i + 1 < step
                ? const Icon(Icons.check, size: 14, color: AppColors.navyDark)
                : Text('${i + 1}', style: TextStyle(color: i + 1 <= step ? AppColors.navyDark : AppColors.textMuted, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
          const SizedBox(width: 6),
          Text(labels[i], style: TextStyle(color: i + 1 <= step ? AppColors.textPrimary : AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
          if (i < 2) Expanded(child: Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 8), color: i + 1 < step ? AppColors.orange : Colors.white.withValues(alpha: 0.1))),
        ],
      ],
    );
  }
}

class _CustomerStep extends ConsumerStatefulWidget {
  const _CustomerStep({required this.onPicked});
  final ValueChanged<Customer> onPicked;
  @override
  ConsumerState<_CustomerStep> createState() => _CustomerStepState();
}

class _CustomerStepState extends ConsumerState<_CustomerStep> {
  final _phone = TextEditingController();
  Customer? _found;
  bool _searched = false;
  bool _loading = false;
  bool _creatingNew = false;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  bool _saving = false;

  Future<void> _search() async {
    if (_phone.text.trim().isEmpty) return;
    setState(() { _loading = true; _searched = false; });
    try {
      final c = await ref.read(customersApiProvider).getByPhone(_phone.text.trim());
      setState(() { _found = c; _searched = true; _creatingNew = c == null; });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createCustomer() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required')));
      return;
    }
    setState(() => _saving = true);
    try {
      final c = await ref.read(customersApiProvider).create(Customer(id: '', name: _name.text.trim(), phone: _phone.text.trim(), email: _email.text.trim(), address: _address.text.trim()));
      ref.invalidate(customersListProvider);
      widget.onPicked(c);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Find or create customer', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
          const Text('Search by phone number.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 14),
          GlassTextField(controller: _phone, hint: '0300-1234567', prefixIcon: Icons.phone, keyboardType: TextInputType.phone),
          const SizedBox(height: 12),
          GlassButton(label: 'Search', loading: _loading, onPressed: _loading ? null : _search),
          if (_searched && _found != null) ...[
            const SizedBox(height: 14),
            GlassCard(
              onTap: () => widget.onPicked(_found!),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_found!.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                  Text(_found!.phone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ]),
            ),
          ],
          if (_searched && _creatingNew) ...[
            const SizedBox(height: 14),
            const Text('New Customer', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            GlassTextField(controller: _name, label: 'Full Name *'),
            const SizedBox(height: 10),
            GlassTextField(controller: _email, label: 'Email'),
            const SizedBox(height: 10),
            GlassTextField(controller: _address, label: 'Address'),
            const SizedBox(height: 14),
            GlassButton(label: 'Create & Continue', loading: _saving, onPressed: _saving ? null : _createCustomer),
          ],
        ],
      ),
    );
  }
}

class _VehicleStep extends ConsumerWidget {
  const _VehicleStep({required this.customer, required this.onPicked, required this.onBack});
  final Customer customer;
  final ValueChanged<Car> onPicked;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carsAsync = ref.watch(carsListProvider);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Select Vehicle', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                  Text('For ${customer.name}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
              TextButton(onPressed: onBack, child: const Text('Change customer')),
            ],
          ),
          const SizedBox(height: 12),
          carsAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: AppColors.orange))),
            error: (e, _) => Text('$e', style: const TextStyle(color: AppColors.danger)),
            data: (allCars) {
              final cars = allCars.where((c) => c.customerId == customer.id).toList();
              if (cars.isEmpty) return const SizedBox();
              return Column(
                children: [
                  for (final c in cars)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        onTap: () => onPicked(c),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.plate, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                            Text('${c.company} ${c.model}'.trim(), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          ])),
                          const Icon(Icons.chevron_right, color: AppColors.textMuted),
                        ]),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          CarForm(customerId: customer.id, onCreated: onPicked),
        ],
      ),
    );
  }
}

class _ActionStep extends StatelessWidget {
  const _ActionStep({required this.customer, required this.car, required this.onBack, required this.onDone});
  final Customer customer;
  final Car car;
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Choose Action', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                  Text('${customer.name} · ${car.plate} · ${car.company}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
              TextButton(onPressed: onBack, child: const Text('Change vehicle')),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GlassCard(
                  onTap: () {
                    context.push('/estimates/new?customerId=${customer.id}&carId=${car.id}');
                    onDone();
                  },
                  child: const Column(children: [
                    Icon(Icons.description_outlined, color: AppColors.info, size: 28),
                    SizedBox(height: 10),
                    Text('Create Estimate', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Quote work before approval', style: TextStyle(color: AppColors.textMuted, fontSize: 11), textAlign: TextAlign.center),
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  onTap: () {
                    context.push('/invoices/new?customerId=${customer.id}&carId=${car.id}');
                    onDone();
                  },
                  child: const Column(children: [
                    Icon(Icons.receipt_long_outlined, color: AppColors.orange, size: 28),
                    SizedBox(height: 10),
                    Text('Create Invoice', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Bill for completed work', style: TextStyle(color: AppColors.textMuted, fontSize: 11), textAlign: TextAlign.center),
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
