import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

class EditParentScreen extends ConsumerStatefulWidget {
  const EditParentScreen({super.key});

  @override
  ConsumerState<EditParentScreen> createState() => _EditParentScreenState();
}

class _EditParentScreenState extends ConsumerState<EditParentScreen> {
  final _parentName = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _parentName.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final profile = await ref.read(profileRepositoryProvider).getProfile(user.id);
    _parentName.text = profile?.parentName ?? '';
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _saving = true);
    await ref.read(profileRepositoryProvider).updateProfile(
          userId: user.id,
          parentName: _parentName.text.trim().isEmpty ? null : _parentName.text.trim(),
        );
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Parent data saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SafeAppBar(title: const Text('Parent Data')),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ResponsiveCenter(
                    maxWidth: 440,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Optional - used to personalize the app for you. '
                          'Leave it blank if you\'d rather not.',
                          style: TextStyle(color: AppColors.mist, fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: const [
                            Icon(Icons.family_restroom, size: 18, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text('Parent', style: TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        AppTextField(
                          controller: _parentName,
                          label: "Parent's Name (optional)",
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Save'),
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
