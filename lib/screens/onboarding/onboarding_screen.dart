import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/app_colors.dart';
import '../../models/child_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../services/hive_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';

/// Shown once, right after the very first login/register on a device (see
/// the redirect logic in core/router.dart). A single page to (optionally)
/// fill in the parent's and child's name - no slides, just the two fields.
///
/// Everything here is optional and can be skipped - either via the "Skip"
/// button, or by just leaving the fields blank and tapping "Finish".
/// Nothing here is required to use the app: if the user never adds a
/// child, ChildSelector elsewhere already falls back to an "add your
/// child" prompt instead of forcing a pick.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _saving = false;

  final _parentName = TextEditingController();
  final _childName = TextEditingController();
  DateTime? _childBirthDate;

  @override
  void dispose() {
    _parentName.dispose();
    _childName.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _saving = true);
    try {
      // Everything below is best-effort and entirely optional - save
      // whatever was filled in, skip whatever wasn't, and never block
      // getting into the app on a failed save.
      try {
        if (_parentName.text.trim().isNotEmpty) {
          await ref.read(profileRepositoryProvider).updateProfile(
                userId: user.id,
                parentName: _parentName.text.trim(),
              );
        }
        if (_childName.text.trim().isNotEmpty) {
          await ref.read(childrenRepositoryProvider).addChild(
                ChildModel(
                  id: '',
                  parentId: user.id,
                  name: _childName.text.trim(),
                  birthDate: _childBirthDate,
                ),
              );
          ref.invalidate(childrenListProvider);
        }
      } catch (e) {
        debugPrint('Onboarding: skipping save after error - $e');
      }

      await HiveService.setOnboardingDone(user.id);
      if (mounted) context.go('/');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _skip() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    await HiveService.setOnboardingDone(user.id);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecorativeBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8, top: 4),
                  child: TextButton(
                    onPressed: _saving ? null : _skip,
                    child: const Text('Skip'),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: ResponsiveCenter(
                    maxWidth: 440,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Icon(Icons.family_restroom,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text('Parent',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'This input is optional. The data is used to '
                          'personalize your experience and tailor features '
                          'to you and your child.',
                          style: TextStyle(
                            color: AppColors.mist,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        AppTextField(
                          controller: _parentName,
                          label: "Parent's Name",
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 20),
                        const Row(
                          children: [
                            Icon(Icons.child_care,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text('Child',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        AppTextField(
                          controller: _childName,
                          label: "Child's Name",
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 14),
                        _DatePickerField(
                          label: "Child's Birth Date",
                          value: _childBirthDate,
                          firstDate: DateTime(2010),
                          lastDate: DateTime.now(),
                          onChanged: (d) => setState(() => _childBirthDate = d),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _finishOnboarding,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Finish'),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime?> onChanged;

  const _DatePickerField({
    required this.label,
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? lastDate,
          firstDate: firstDate,
          lastDate: lastDate,
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
            const SizedBox(width: 12),
            Text(
              value == null ? label : DateFormat('d MMM yyyy').format(value!),
              style: TextStyle(
                color: value == null ? AppColors.mist : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
