import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';

class NavDestination {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const NavDestination(this.icon, this.activeIcon, this.label);
}

class AdaptiveScaffold extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavDestination> destinations;
  final List<Widget> pages;

  const AdaptiveScaffold({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
    required this.pages,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final useRail = c.maxWidth >= Breakpoints.expanded;
        final body = IndexedStack(index: selectedIndex, children: pages);

        if (useRail) {
          return Scaffold(
            // Removed backgroundColor: Colors.transparent
            body: Row(
              children: [
                NavigationRail(
                  backgroundColor: AppColors.card,
                  selectedIconTheme: const IconThemeData(color: AppColors.yellow),
                  unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
                  selectedLabelTextStyle: const TextStyle(color: AppColors.yellow, fontSize: 12),
                  unselectedLabelTextStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  indicatorColor: AppColors.yellow.withValues(alpha: 0.12),
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelected,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.activeIcon),
                        label: Text(d.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          // Removed backgroundColor: Colors.transparent
          body: body,
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: BottomNavigationBar(
              currentIndex: selectedIndex,
              onTap: onSelected,
              items: [
                for (final d in destinations)
                  BottomNavigationBarItem(
                    icon: Icon(d.icon),
                    activeIcon: Icon(d.activeIcon, color: AppColors.yellow),
                    label: d.label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}