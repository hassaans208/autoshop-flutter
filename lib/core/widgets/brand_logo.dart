import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/data_providers.dart';

/// Small circular logo badge — prefers the tenant's uploaded logo (live
/// Settings), falls back to the locally cached last-known logo while
/// Settings is still loading, and finally to the default Aviner mark if the
/// company has never uploaded one.
class BrandLogo extends ConsumerWidget {
  const BrandLogo({super.key, this.size = 36, this.radius = 10});
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(settingsProvider).value?.logo;
    final cached = ref.watch(cachedBrandingProvider).value?.logo;
    final logo = (live != null && live.isNotEmpty) ? live : cached;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (logo != null && logo.isNotEmpty)
          ? Image.memory(base64Decode(logo.split(',').last), width: size, height: size, fit: BoxFit.cover)
          : Image.asset('assets/brand/mark.png', width: size, height: size, fit: BoxFit.cover),
    );
  }
}
