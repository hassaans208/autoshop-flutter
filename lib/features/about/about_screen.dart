import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_button.dart';
import '../../core/widgets/glass_card.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});
  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((v) => mounted ? setState(() => _info = v) : null);
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final version = _info == null ? '' : 'v${_info!.version} (${_info!.buildNumber})';
    return Scaffold(
      appBar: const GlassAppBar(title: 'About'),
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset('assets/brand/mark.png', width: 88, height: 88, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 14),
                    const Text('Autoshop by AvinerTech', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(version, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Run your workshop like a pro shop', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 8),
                    const Text(
                      'Customers, vehicles, estimates, invoices, payments, number-plate scanning, and an AI assistant that can create records for you by chat — all in one app built for independent workshops and multi-branch shops alike.',
                      style: TextStyle(color: AppColors.textSecondary, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Built by Aviner Technologies', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 8),
                    const Text(
                      'Aviner Technologies builds practical software for growing businesses — from workshop and service management to custom automation. Interested in a white-labelled version for your own workshop chain, or a custom feature? Get in touch.',
                      style: TextStyle(color: AppColors.textSecondary, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    GlassButton(
                      label: 'Visit avinertech.com',
                      icon: Icons.open_in_new,
                      variant: GlassButtonVariant.glass,
                      expand: true,
                      onPressed: () => _open('https://avinertech.com'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text('© Aviner Technologies', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
