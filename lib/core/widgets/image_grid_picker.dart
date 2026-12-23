import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/line_item.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';

/// Camera/gallery photo attachment grid — images are base64-encoded into
/// `ImageItem.dataUrl`, the same contract the backend/web app already use
/// for estimate/invoice attachments (no separate upload endpoint).
class ImageGridPicker extends StatefulWidget {
  const ImageGridPicker({super.key, required this.images, required this.onChanged});
  final List<ImageItem> images;
  final ValueChanged<List<ImageItem>> onChanged;

  @override
  State<ImageGridPicker> createState() => _ImageGridPickerState();
}

class _ImageGridPickerState extends State<ImageGridPicker> {
  final _picker = ImagePicker();
  bool _adding = false;

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 70, maxWidth: 1600);
    if (file == null) return;
    setState(() => _adding = true);
    try {
      final bytes = await file.readAsBytes();
      final mime = file.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      widget.onChanged([...widget.images, ImageItem(id: DateTime.now().microsecondsSinceEpoch.toString(), label: file.name, dataUrl: dataUrl)]);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  void _showMenu() {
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
                    _pick(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined, color: AppColors.orange),
                  title: const Text('Upload Image', style: TextStyle(color: AppColors.textPrimary)),
                  onTap: () {
                    Navigator.pop(context);
                    _pick(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _remove(String id) => widget.onChanged(widget.images.where((i) => i.id != id).toList());

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Photos', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
            IconButton(
              onPressed: _adding ? null : _showMenu,
              icon: _adding
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                  : const Icon(Icons.add_a_photo_outlined, color: AppColors.orange),
            ),
          ],
        ),
        if (widget.images.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('No photos yet.', style: TextStyle(color: AppColors.textSecondary)))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.images.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
            itemBuilder: (context, i) {
              final img = widget.images[i];
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(base64Decode(img.dataUrl.split(',').last), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: GestureDetector(
                      onTap: () => _remove(img.id),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: const Icon(Icons.close, color: Colors.white, size: 14),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
