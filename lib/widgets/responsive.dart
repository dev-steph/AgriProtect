import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Centers content and caps width so mobile mockups scale cleanly on Windows/web.
///
/// Important: must **not** expand vertically when height is unbounded (e.g. inside
/// [Scaffold.bottomNavigationBar]), or the nav bar steals the whole screen and
/// the body becomes blank (0 height).
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.child,
    this.maxWidth = 480,
    this.padding,
    this.backgroundColor,
    this.expand = true,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;

  /// When false, only as tall as [child] (use for bottom navigation bars).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final content = padding == null
        ? child
        : Padding(padding: padding!, child: child);

    final constrained = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: expand
          ? SizedBox(width: maxWidth, child: content)
          : content,
    );

    if (!expand) {
      // Shrink-wrap height for bottom bars / intrinsic layouts.
      return ColoredBox(
        color: backgroundColor ?? AppColors.background,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          widthFactor: 1,
          child: constrained,
        ),
      );
    }

    return ColoredBox(
      color: backgroundColor ?? AppColors.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxH = constraints.maxHeight;
          final maxW = constraints.maxWidth;
          final width = maxW.isFinite ? maxW.clamp(0.0, maxWidth) : maxWidth;

          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              height: maxH.isFinite ? maxH : null,
              child: content,
            ),
          );
        },
      ),
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      ),
    );
  }
}

class PrimaryPillButton extends StatelessWidget {
  const PrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color ?? AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 18),
                  ],
                ],
              ),
      ),
    );
  }
}

class AccentPillButton extends StatelessWidget {
  const AccentPillButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.primaryDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class StepBadge extends StatelessWidget {
  const StepBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    this.showBack = false,
    this.onBack,
    this.trailing,
    this.title = 'AgriProtect',
  });

  final bool showBack;
  final VoidCallback? onBack;
  final Widget? trailing;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: onBack ?? () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            )
          else
            const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const Spacer(),
          trailing ??
              const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.surfaceSoft,
                child: Icon(Icons.person_outline, color: AppColors.primary, size: 20),
              ),
        ],
      ),
    );
  }
}

class FarmerBottomNav extends StatelessWidget {
  const FarmerBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.shield_outlined, Icons.shield, 'Policies'),
    (Icons.cloud_outlined, Icons.cloud, 'Weather'),
    (Icons.payments_outlined, Icons.payments, 'Payments'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return _PillNavBar(items: _items, index: index, onChanged: onChanged);
  }
}

class AdminBottomNav extends StatelessWidget {
  const AdminBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
    (Icons.people_outline, Icons.people, 'Users'),
    (Icons.description_outlined, Icons.description, 'Policies'),
    (Icons.notifications_active_outlined, Icons.notifications_active, 'Triggers'),
    (Icons.payments_outlined, Icons.payments, 'Payments'),
    (Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return _PillNavBar(items: _items, index: index, onChanged: onChanged);
  }
}

class _PillNavBar extends StatelessWidget {
  const _PillNavBar({
    required this.items,
    required this.index,
    required this.onChanged,
  });

  final List<(IconData, IconData, String)> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = i == index;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected ? item.$2 : item.$1,
                          size: 20,
                          color: selected ? Colors.white : AppColors.navInactive,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.navInactive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w800,
        fontSize: 12,
        letterSpacing: 0.8,
      ),
    );
  }
}

class MoneyText extends StatelessWidget {
  const MoneyText(this.value, {super.key, this.style, this.compact = false});

  final num? value;
  final TextStyle? style;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final v = value ?? 0;
    String text;
    if (compact && v.abs() >= 1000000) {
      text = 'K ${(v / 1000000).toStringAsFixed(1)}M';
    } else if (compact && v.abs() >= 1000) {
      text = 'K ${(v / 1000).toStringAsFixed(v.abs() >= 10000 ? 0 : 1)}K';
    } else {
      text = 'K ${v.toStringAsFixed(v % 1 == 0 ? 0 : 2)}';
    }
    return Text(
      text,
      style: style ??
          const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
            fontSize: 18,
          ),
    );
  }
}
