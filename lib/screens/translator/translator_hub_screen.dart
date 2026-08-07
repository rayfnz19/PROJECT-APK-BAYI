import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';

class TranslatorHubScreen extends StatelessWidget {
  const TranslatorHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecorativeBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ResponsiveCenter(
              maxWidth: 440,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Text('Baby Translator', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Record or upload the crying sound, and let AI help explain '
                    'what your little one might need.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: Image.asset(
                      'assets/images/press_the_button.png',
                      height: 180,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.child_care,
                        size: 120,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/translator/record'),
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Record Audio'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/translator/upload'),
                    icon: const Icon(Icons.upload_file_rounded),
                    label: const Text('Upload Audio'),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => context.push('/translator/history'),
                    icon: const Icon(Icons.history_rounded),
                    label: const Text('View Analysis History'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
