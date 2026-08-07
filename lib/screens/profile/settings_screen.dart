import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SafeAppBar(title: const Text('Settings')),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ResponsiveCenter(
                maxWidth: 560,
                child: Column(
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.info_outline, color: AppColors.primary),
                        title: const Text('About Baby Translator'),
                        subtitle: const Text('v1.0.0 - MVP'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.description_outlined, color: AppColors.primary),
                        title: const Text('Terms Of Use'),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.mist),
                        onTap: () => context.push('/legal/${AppConfig.docTypeTermsOfUse}'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                        title: const Text('Privacy Policy'),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.mist),
                        onTap: () => context.push('/legal/${AppConfig.docTypePrivacyPolicy}'),
                      ),
                    ),
                    // TODO: add notification toggle, language, etc. when needed
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
