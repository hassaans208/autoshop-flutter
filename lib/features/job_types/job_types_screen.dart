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

class JobTypesScreen extends ConsumerStatefulWidget {
  const JobTypesScreen({super.key});
  @override
  ConsumerState<JobTypesScreen> createState() => _JobTypesScreenState();
}

class _JobTypesScreenState extends ConsumerState<JobTypesScreen> {
  List<_EditableJobType>? _entries;
  bool _saving = false;

  void _initFrom(List<JobTypeEntry> data) {
    _entries ??= data.map((e) => _EditableJobType(name: e.name, subtypes: [...e.subtypes])).toList();
  }

  void _addJobType() => setState(() => _entries!.add(_EditableJobType(name: '', subtypes: [])));
  void _removeJobType(int i) => setState(() => _entries!.removeAt(i));
  void _addSubtype(int i) => setState(() => _entries![i].subtypes.add(''));
  void _removeSubtype(int i, int j) => setState(() => _entries![i].subtypes.removeAt(j));

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    try {
      final list = _entries!
          .where((e) => e.name.trim().isNotEmpty)
          .map((e) => JobTypeEntry(name: e.name.trim(), subtypes: e.subtypes.map((s) => s.trim()).where((s) => s.isNotEmpty).toList()))
          .toList();
      await ref.read(jobTypesApiProvider).replace(list);
      ref.invalidate(jobTypesListProvider);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Job types saved')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobTypesAsync = ref.watch(jobTypesListProvider);
    return Scaffold(
      appBar: const GlassAppBar(title: 'Job Types'),
      body: GlassBackground(
        child: SafeArea(
          child: AsyncView<List<JobTypeEntry>>(
            value: jobTypesAsync,
            onRetry: () => ref.invalidate(jobTypesListProvider),
            data: (data) {
              _initFrom(data);
              final entries = _entries!;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  for (var i = 0; i < entries.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                child: GlassTextField(
                                  hint: 'Job type name',
                                  controller: TextEditingController(text: entries[i].name)..selection = TextSelection.collapsed(offset: entries[i].name.length),
                                  onChanged: (v) => entries[i].name = v,
                                ),
                              ),
                              IconButton(onPressed: () => _removeJobType(i), icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
                            ]),
                            const SizedBox(height: 8),
                            for (var j = 0; j < entries[i].subtypes.length; j++)
                              Padding(
                                padding: const EdgeInsets.only(left: 16, bottom: 8),
                                child: Row(children: [
                                  Expanded(
                                    child: GlassTextField(
                                      hint: 'Subtype',
                                      controller: TextEditingController(text: entries[i].subtypes[j])..selection = TextSelection.collapsed(offset: entries[i].subtypes[j].length),
                                      onChanged: (v) => entries[i].subtypes[j] = v,
                                    ),
                                  ),
                                  IconButton(onPressed: () => _removeSubtype(i, j), icon: const Icon(Icons.close, color: AppColors.textMuted, size: 18)),
                                ]),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(left: 16),
                              child: GlassButton(label: 'Add Subtype', icon: Icons.add, variant: GlassButtonVariant.glass, onPressed: () => _addSubtype(i)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  GlassButton(label: 'Add Job Type', icon: Icons.add, variant: GlassButtonVariant.glass, expand: true, onPressed: _addJobType),
                  const SizedBox(height: 16),
                  GlassButton(label: 'Save All', icon: Icons.check, loading: _saving, expand: true, onPressed: _saving ? null : _saveAll),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EditableJobType {
  _EditableJobType({required this.name, required this.subtypes});
  String name;
  List<String> subtypes;
}
