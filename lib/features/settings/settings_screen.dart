import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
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

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _loaded = false;
  late TextEditingController _name, _tagline, _currency, _estPrefix, _invPrefix;
  String _logo = '';
  bool _saving = false;
  bool _pickingLogo = false;

  void _initFrom(WorkshopSettings s) {
    if (_loaded) return;
    _name = TextEditingController(text: s.workshopName);
    _tagline = TextEditingController(text: s.tagline);
    _currency = TextEditingController(text: s.currency);
    _estPrefix = TextEditingController(text: s.estPrefix);
    _invPrefix = TextEditingController(text: s.invPrefix);
    _logo = s.logo;
    _loaded = true;
  }

  Future<void> _pickLogo() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 512);
    if (file == null) return;
    setState(() => _pickingLogo = true);
    try {
      final bytes = await file.readAsBytes();
      final mime = file.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      setState(() => _logo = 'data:$mime;base64,${base64Encode(bytes)}');
    } finally {
      if (mounted) setState(() => _pickingLogo = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(settingsApiProvider).update(WorkshopSettings(
            workshopName: _name.text.trim(),
            tagline: _tagline.text.trim(),
            currency: _currency.text.trim(),
            estPrefix: _estPrefix.text.trim(),
            invPrefix: _invPrefix.text.trim(),
            logo: _logo,
          ));
      ref.invalidate(settingsProvider);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    return Scaffold(
      appBar: const GlassAppBar(title: 'Settings'),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<WorkshopSettings>(
            value: settingsAsync,
            onRetry: () => ref.invalidate(settingsProvider),
            data: (settings) {
              _initFrom(settings);
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Workshop', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 56,
                                height: 56,
                                color: Colors.white.withValues(alpha: 0.08),
                                child: _logo.isEmpty
                                    ? const Icon(Icons.store_outlined, color: AppColors.textSecondary)
                                    : Image.memory(base64Decode(_logo.split(',').last), fit: BoxFit.cover),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: GlassButton(
                                label: _logo.isEmpty ? 'Upload Logo' : 'Change Logo',
                                icon: Icons.add_a_photo_outlined,
                                variant: GlassButtonVariant.glass,
                                loading: _pickingLogo,
                                onPressed: _pickingLogo ? null : _pickLogo,
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          'Shown on the login screen, in the app menu, and on the website once saved.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                        ),
                        const SizedBox(height: 14),
                        GlassTextField(controller: _name, label: 'Workshop Name'),
                        const SizedBox(height: 10),
                        GlassTextField(controller: _tagline, label: 'Tagline'),
                        const SizedBox(height: 10),
                        GlassTextField(controller: _currency, label: 'Currency', hint: 'PKR'),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: GlassTextField(controller: _estPrefix, label: 'Estimate Prefix', hint: 'EST')),
                          const SizedBox(width: 10),
                          Expanded(child: GlassTextField(controller: _invPrefix, label: 'Invoice Prefix', hint: 'INV')),
                        ]),
                        const SizedBox(height: 16),
                        GlassButton(label: 'Save Settings', icon: Icons.check, loading: _saving, expand: true, onPressed: _saving ? null : _save),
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
}
