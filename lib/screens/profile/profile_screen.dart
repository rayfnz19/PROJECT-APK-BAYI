import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../providers/auth_providers.dart';
import '../../services/revenuecat_service.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final name = user?.userMetadata?['full_name'] ?? 'Parent';

    return Scaffold(
      body: DecorativeBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ResponsiveCenter(
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.cardLight,
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                      ),
                      child: const Icon(Icons.person, size: 34, color: AppColors.primary),
                    ),
                    const SizedBox(height: 12),
                    Text(name,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(user?.email ?? '',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 28),
                    _ProfileTile(
                      icon: Icons.auto_awesome,
                      title: 'AI Credits',
                      onTap: () => context.push('/credits'),
                    ),
                    const SizedBox(height: 10),
                    _ProfileTile(
                      icon: Icons.badge_outlined,
                      title: 'Parent Data',
                      onTap: () => context.push('/profile/parent'),
                    ),
                    const SizedBox(height: 10),
                    _ProfileTile(
                      icon: Icons.child_care,
                      title: 'Child Data',
                      onTap: () => context.push('/profile/children'),
                    ),
                    const SizedBox(height: 10),
                    _ProfileTile(
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      onTap: () => context.push('/profile/settings'),
                    ),
                    const SizedBox(height: 20),
                    _ProfileTile(
                      icon: Icons.logout_rounded,
                      title: 'Log Out',
                      color: AppColors.danger,
                      onTap: () async {
                        await RevenueCatService.logOut();
                        await ref.read(authServiceProvider).signOut();
                      },
                    ),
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

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color ?? AppColors.primary),
        title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        trailing: Icon(Icons.chevron_right, color: color ?? AppColors.mist),
        onTap: onTap,
      ),
    );
  }
}
