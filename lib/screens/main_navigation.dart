import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shuffleup/theme.dart';

/// Main navigation wrapper with bottom nav bar
class MainNavigation extends StatelessWidget {
  final Widget child;
  final ValueNotifier<int>? pageNotifier;

  const MainNavigation({super.key, required this.child, this.pageNotifier});

  @override
  Widget build(BuildContext context) => Scaffold(body: child, bottomNavigationBar: _BottomNav(pageNotifier: pageNotifier));
}

class _BottomNav extends StatelessWidget {
  final ValueNotifier<int>? pageNotifier;

  const _BottomNav({this.pageNotifier});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final ValueNotifier<int> effectiveNotifier = pageNotifier ?? ValueNotifier<int>(0);

    return Container(
      decoration: BoxDecoration(
        color: scheme.primary,
        boxShadow: [
          BoxShadow(color: scheme.shadow.withValues(alpha: 0.10), blurRadius: 8, offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: ValueListenableBuilder<int>(
            valueListenable: effectiveNotifier,
            builder: (context, notifierIndex, _) {
              final int selectedIndex = notifierIndex;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Icons.home_rounded,
                    label: 'Home',
                    isActive: selectedIndex == 0,
                    onTap: () {
                      context.go('/');
                      effectiveNotifier.value = 0;
                    },
                  ),
                  _NavItem(
                    icon: Icons.casino_rounded,
                    label: 'Dice',
                    isActive: selectedIndex == 1,
                    onTap: () {
                      context.go('/');
                      effectiveNotifier.value = 1;
                    },
                  ),
                  _NavItem(
                    icon: Icons.access_time_rounded,
                    label: 'Timer',
                    isActive: selectedIndex == 2,
                    onTap: () {
                      context.go('/');
                      effectiveNotifier.value = 2;
                    },
                  ),
                  _NavItem(
                    icon: Icons.format_list_numbered_rounded,
                    label: 'Score',
                    isActive: selectedIndex == 3,
                    onTap: () {
                      context.go('/');
                      effectiveNotifier.value = 3;
                    },
                  ),
                  _NavItem(
                    icon: Icons.layers_rounded,
                    label: 'Cards',
                    isActive: selectedIndex == 4,
                    onTap: () {
                      context.go('/');
                      effectiveNotifier.value = 4;
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({required this.icon, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    final Color fg = isActive ? AppColorTokens.navActiveForeground : scheme.onPrimary.withValues(alpha: 0.70);
    final Color bg = isActive ? AppColorTokens.navActiveBackground : Colors.transparent;

    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 26),
            const SizedBox(height: 6),
            Text(label, style: context.textStyles.labelLarge!.withColor(fg).semiBold),
          ],
        ),
      ),
    );
  }
}
