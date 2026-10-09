import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/responsive.dart';

enum AppEntryRole { farmer, cooperative, admin }

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({
    super.key,
    required this.onSelect,
    this.onBack,
  });

  final ValueChanged<AppEntryRole> onSelect;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              if (onBack != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Welcome to AgriProtect',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose your role to continue',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 15),
              ),
              const SizedBox(height: 28),
              _RoleCard(
                selected: true,
                icon: Icons.agriculture,
                iconBg: AppColors.primary,
                iconColor: Colors.white,
                title: 'Farmer',
                subtitle:
                    'Manage your fields, monitor weather, and access crop insurance.',
                cta: 'Select Role →',
                onTap: () => onSelect(AppEntryRole.farmer),
              ),
              const SizedBox(height: 14),
              _RoleCard(
                icon: Icons.groups_outlined,
                title: 'Cooperative',
                subtitle:
                    'Oversee multiple farmers, manage payouts, and aggregate data.',
                onTap: () => onSelect(AppEntryRole.cooperative),
              ),
              const SizedBox(height: 14),
              _RoleCard(
                icon: Icons.verified_user_outlined,
                title: 'Admin',
                subtitle:
                    'System configuration, policy management, and regional analytics.',
                onTap: () => onSelect(AppEntryRole.admin),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.selected = false,
    this.iconBg,
    this.iconColor,
    this.cta,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool selected;
  final Color? iconBg;
  final Color? iconColor;
  final String? cta;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: selected ? AppColors.surfaceMint : AppColors.surface,
      borderColor: selected ? AppColors.primary : AppColors.border,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: iconBg ?? AppColors.surfaceSoft,
            child: Icon(icon, color: iconColor ?? AppColors.primary, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
          if (cta != null) ...[
            const SizedBox(height: 14),
            Text(
              cta!,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
