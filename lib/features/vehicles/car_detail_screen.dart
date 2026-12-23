import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/api/api_client.dart';
import '../../core/models/car.dart';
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

class CarDetailScreen extends ConsumerStatefulWidget {
  const CarDetailScreen({super.key, required this.carId});
  final String carId;

  @override
  ConsumerState<CarDetailScreen> createState() => _CarDetailScreenState();
}

class _CarDetailScreenState extends ConsumerState<CarDetailScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  bool _editing = false;
  bool _saving = false;
  bool _scanning = false;
  bool _initialized = false;
  final _picker = ImagePicker();
  late TextEditingController _plate, _chassis, _company, _model, _year, _colorLabel, _mileage, _notes;

  @override
  void dispose() {
    _tabs.dispose();
    if (_initialized) {
      for (final c in [_plate, _chassis, _company, _model, _year, _colorLabel, _mileage, _notes]) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _initControllers(Car c) {
    if (_initialized) return;
    _plate = TextEditingController(text: c.plate);
    _chassis = TextEditingController(text: c.chassis);
    _company = TextEditingController(text: c.company);
    _model = TextEditingController(text: c.model);
    _year = TextEditingController(text: c.year?.toString() ?? '');
    _colorLabel = TextEditingController(text: c.colorLabel);
    _mileage = TextEditingController(text: c.mileage.toString());
    _notes = TextEditingController(text: c.notes);
    _initialized = true;
  }

  Future<void> _scanPhoto(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    setState(() => _scanning = true);
    try {
      final bytes = await file.readAsBytes();
      final result = await ref.read(carsApiProvider).detectPlate(bytes, file.name);
      if (!mounted) return;
      if (result.plate != null) {
        setState(() => _plate.text = result.plate!.toUpperCase());
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Plate detected — please verify it's correct")));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't read the plate, please enter it manually")));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't read the plate, please enter it manually")));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  void _showScanMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined, color: AppColors.orange),
                  title: const Text('Take Photo', style: TextStyle(color: AppColors.textPrimary)),
                  onTap: () {
                    Navigator.pop(context);
                    _scanPhoto(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined, color: AppColors.orange),
                  title: const Text('Upload Image', style: TextStyle(color: AppColors.textPrimary)),
                  onTap: () {
                    Navigator.pop(context);
                    _scanPhoto(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(Car current) async {
    setState(() => _saving = true);
    try {
      await ref.read(carsApiProvider).update(
            widget.carId,
            Car(
              id: widget.carId,
              customerId: current.customerId,
              plate: _plate.text.trim(),
              chassis: _chassis.text.trim(),
              company: _company.text.trim(),
              model: _model.text.trim(),
              year: int.tryParse(_year.text),
              color: current.color,
              colorLabel: _colorLabel.text.trim(),
              mileage: int.tryParse(_mileage.text) ?? 0,
              notes: _notes.text.trim(),
            ),
          );
      ref.invalidate(carsListProvider);
      if (mounted) setState(() => _editing = false);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carsAsync = ref.watch(carsListProvider);
    final user = ref.watch(authControllerProvider).value;
    final canDelete = user != null && (user.role == Roles.owner || user.role == Roles.manager);
    final canEdit = user != null && (user.role == Roles.owner || user.role == Roles.manager || user.role == Roles.receptionist);

    return Scaffold(
      appBar: const GlassAppBar(title: 'Vehicle'),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<Car>>(
            value: carsAsync,
            onRetry: () => ref.invalidate(carsListProvider),
            data: (allCars) {
              Car? car;
              for (final c in allCars) {
                if (c.id == widget.carId) car = c;
              }
              if (car == null) return const Center(child: Text('Vehicle not found.', style: TextStyle(color: AppColors.textSecondary)));
              _initControllers(car);

              final estimatesAsync = ref.watch(estimatesListProvider);
              final invoicesAsync = ref.watch(invoicesListProvider);
              final estimates = (estimatesAsync.value ?? []).where((e) => e.carId == car!.id).toList();
              final invoices = (invoicesAsync.value ?? []).where((i) => i.carId == car!.id).toList();
              final totalSpent = invoices.fold<double>(0, (s, i) => s + i.paid);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!_editing) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(car.plate, style: const TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
                                      Text('${car.company} ${car.model}'.trim(), style: const TextStyle(color: AppColors.textSecondary)),
                                      Text('${car.year ?? ''} · ${car.colorLabel}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                if (canEdit)
                                  GlassButton(label: '', icon: Icons.edit_outlined, variant: GlassButtonVariant.glass, onPressed: () => setState(() => _editing = true)),
                              ],
                            ),
                          ] else ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(child: GlassTextField(controller: _plate, label: 'Plate', textCapitalization: TextCapitalization.characters)),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 48,
                                  width: 48,
                                  child: GlassButton(label: '', icon: Icons.camera_alt_outlined, variant: GlassButtonVariant.glass, loading: _scanning, onPressed: _scanning ? null : _showScanMenu),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _chassis, label: 'Chassis'),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _company, label: 'Company'),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _model, label: 'Model'),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(child: GlassTextField(controller: _year, label: 'Year', keyboardType: TextInputType.number)),
                              const SizedBox(width: 10),
                              Expanded(child: GlassTextField(controller: _mileage, label: 'Mileage', keyboardType: TextInputType.number)),
                            ]),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _colorLabel, label: 'Color'),
                            const SizedBox(height: 10),
                            GlassTextField(controller: _notes, label: 'Notes', maxLines: 2),
                            const SizedBox(height: 14),
                            Row(children: [
                              GlassButton(label: 'Save', icon: Icons.save_outlined, loading: _saving, onPressed: _saving ? null : () => _save(car!)),
                              const SizedBox(width: 10),
                              GlassButton(label: 'Cancel', variant: GlassButtonVariant.glass, onPressed: () => setState(() => _editing = false)),
                            ]),
                          ],
                          const SizedBox(height: 12),
                          Wrap(spacing: 8, children: [
                            StatusBadge(label: '${estimates.length + invoices.length} visit(s)', color: AppColors.info),
                            StatusBadge(label: 'Spent ${pkr(totalSpent)}', color: AppColors.success),
                          ]),
                          if (canDelete && !_editing) ...[
                            const SizedBox(height: 12),
                            GlassButton(label: 'Delete Vehicle', icon: Icons.delete_outline, variant: GlassButtonVariant.danger, onPressed: () => _confirmDelete(context)),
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
                    tabs: [Tab(text: 'Estimates (${estimates.length})'), Tab(text: 'Invoices (${invoices.length})')],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _JobsList(items: estimates, isInvoice: false),
                        _JobsList(items: invoices, isInvoice: true),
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
        title: const Text('Delete vehicle?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(carsApiProvider).remove(widget.carId);
                ref.invalidate(carsListProvider);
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

class _JobsList extends StatelessWidget {
  const _JobsList({required this.items, required this.isInvoice});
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
