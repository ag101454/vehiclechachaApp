import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/adaptive_scaffold.dart';
import 'home/home_screen.dart';
import 'cars/new_cars_screen.dart';
import 'guides/guides_screen.dart';
import 'wallpapers/wallpapers_screen.dart';
import 'chat/chat_rooms_screen.dart';
import 'profile/profile_screen.dart';
import 'admin/admin_dashboard.dart';
import 'admin/admin_vehicles.dart';
import 'admin/admin_reviews.dart';
import 'admin/admin_mashwara.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.bootstrapped) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final destinations = auth.isAdmin
        ? const [
      NavDestination(Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
      NavDestination(Icons.directions_car_outlined, Icons.directions_car, 'Vehicles'),
      NavDestination(Icons.rate_review_outlined, Icons.rate_review, 'Reviews'),
      NavDestination(Icons.support_agent_outlined, Icons.support_agent, 'Mashwara'),
      NavDestination(Icons.settings_outlined, Icons.settings, 'Settings'),
    ]
        : const [
      NavDestination(Icons.home_outlined, Icons.home, 'Home'),
      NavDestination(Icons.directions_car_outlined, Icons.directions_car, 'New Cars'),
      NavDestination(Icons.menu_book_outlined, Icons.menu_book, 'Guides'),
      NavDestination(Icons.wallpaper_outlined, Icons.wallpaper, 'Wallpapers'),
      NavDestination(Icons.forum_outlined, Icons.forum, 'Group Chat'),
    ];

    final pages = auth.isAdmin
        ? [
      const AdminDashboard(),
      const AdminVehicles(),
      const AdminReviews(),
      const AdminMashwara(),
      const ProfileScreen(),
    ]
        : [
      const HomeScreen(),
      const NewCarsScreen(),
      const GuidesScreen(),
      const WallpapersScreen(),
      const ChatRoomsScreen(),
    ];

    return AdaptiveScaffold(
      selectedIndex: _index.clamp(0, pages.length - 1),
      onSelected: (i) => setState(() => _index = i),
      destinations: destinations,
      pages: pages,
    );
  }
}