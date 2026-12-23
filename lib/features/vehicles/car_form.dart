import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/api/api_client.dart';
import '../../core/models/car.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';

/// Shared "new vehicle" form (customer-context), reused by the New Job
/// wizard and the "Add Vehicle" action on a Customer's detail screen —
/// mirrors `CarForm` in the web app's new-job.tsx.
class CarForm extends ConsumerStatefulWidget {
  const CarForm({super.key, required this.customerId, required this.onCreated, this.onCancel});
  final String customerId;
  final ValueChanged<Car> onCreated;
  final VoidCallback? onCancel;

  @override
  ConsumerState<CarForm> createState() => _CarFormState();
}

class _CarFormState extends ConsumerState<CarForm> {
  final _plate = TextEditingController();
  final _chassis = TextEditingController();
  final _company = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController(text: '${DateTime.now().year}');
  final _colorLabel = TextEditingController();
  final _mileage = TextEditingController(text: '0');
  final _notes = TextEditingController();

  bool _saving = false;
  bool _scanning = false;
  final _picker = ImagePicker();

  @override
  void dispose() {
    for (final c in [_plate, _chassis, _company, _model, _year, _colorLabel, _mileage, _notes]) {
      c.dispose();
    }
    super.dispose();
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't read the plate, please enter it manually")));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _submit() async {
    if (_plate.text.trim().isEmpty || _company.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plate and Company are required')));
      return;
    }
    setState(() => _saving = true);
    try {
      final car = await ref.read(carsApiProvider).create(Car(
            id: '',
            customerId: widget.customerId,
            plate: _plate.text.trim(),
            chassis: _chassis.text.trim(),
            company: _company.text.trim(),
            model: _model.text.trim(),
            year: int.tryParse(_year.text),
            colorLabel: _colorLabel.text.trim(),
            mileage: int.tryParse(_mileage.text) ?? 0,
            notes: _notes.text.trim(),
          ));
      ref.invalidate(carsListProvider);
      widget.onCreated(car);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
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

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('New Vehicle', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: GlassTextField(controller: _plate, label: 'Number Plate *', hint: 'ABC123', textCapitalization: TextCapitalization.characters)),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                width: 48,
                child: GlassButton(
                  label: '',
                  variant: GlassButtonVariant.glass,
                  loading: _scanning,
                  icon: Icons.camera_alt_outlined,
                  onPressed: _scanning ? null : _showScanMenu,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GlassTextField(controller: _chassis, label: 'Chassis / VIN'),
          const SizedBox(height: 12),
          GlassTextField(controller: _company, label: 'Company *', hint: 'Toyota, Honda, ...'),
          const SizedBox(height: 12),
          GlassTextField(controller: _model, label: 'Model'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: GlassTextField(controller: _year, label: 'Year', keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: GlassTextField(controller: _mileage, label: 'Mileage', keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 12),
          GlassTextField(controller: _colorLabel, label: 'Color', hint: 'e.g. Pearl White'),
          const SizedBox(height: 12),
          GlassTextField(controller: _notes, label: 'Notes / Known Issues', maxLines: 2),
          const SizedBox(height: 16),
          Row(
            children: [
              GlassButton(label: 'Save Vehicle', loading: _saving, onPressed: _saving ? null : _submit),
              if (widget.onCancel != null) ...[
                const SizedBox(width: 10),
                GlassButton(label: 'Cancel', variant: GlassButtonVariant.glass, onPressed: widget.onCancel),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
