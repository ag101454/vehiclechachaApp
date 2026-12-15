import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';
import 'admin_guide_editor.dart';
import 'admin_wallpapers.dart';
import 'admin_notifications.dart';
import 'admin_guides_list.dart';
import '../chat/chat_rooms_screen.dart'; // <-- IMPORT CHAT ROOMS

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Stream<Map<String, dynamic>> _statsStream;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _statsStream = context.read<ApiService>().getAdminStatsStream();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Dashboard')),
      body: ResponsiveContent(
        child: StreamBuilder<Map<String, dynamic>>(
          stream: _statsStream,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.yellow));
            }
            if (snap.hasError) {
              return AppErrorView(error: snap.error, onRetry: () => setState(_load));
            }

            final stats = snap.data ?? {
              'totalVehicles': 0, 'totalReviews': 0, 'totalGuides': 0, 'totalChats': 0
            };

            return ListView(
              padding: context.pagePadding,
              children: [
                LayoutBuilder(builder: (context, c) {
                  final cols = c.maxWidth > 600 ? 4 : 2;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: cols,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.2,
                    children: [
                      _statCard('Vehicles', stats['totalVehicles'], Icons.directions_car),
                      _statCard('Reviews', stats['totalReviews'], Icons.rate_review),
                      _statCard('Guides', stats['totalGuides'], Icons.menu_book),
                      _statCard('Chats', stats['totalChats'], Icons.forum),
                    ],
                  );
                }),
                const SizedBox(height: 24),
                const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                // --- NEW: Admin Chat Access ---
                ListTile(
                  tileColor: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  leading: const Icon(Icons.forum, color: AppColors.yellow),
                  title: const Text('Join Group Chats'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ChatRoomsScreen()),
                    );
                  },
                ),
                const SizedBox(height: 12),
                // --------------------------------

                ListTile(
                  tileColor: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  leading: const Icon(Icons.menu_book, color: AppColors.yellow),
                  title: const Text('Manage Guides'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminGuidesList()),
                    );
                  },
                ),
                const SizedBox(height: 12),

                ListTile(
                  tileColor: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  leading: const Icon(Icons.edit_note, color: AppColors.yellow),
                  title: const Text('Write New Guide'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminGuideEditor()),
                    );
                  },
                ),
                const SizedBox(height: 12),

                ListTile(
                  tileColor: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  leading: const Icon(Icons.wallpaper, color: AppColors.yellow),
                  title: const Text('Manage Wallpapers'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminWallpapers()),
                    );
                  },
                ),
                const SizedBox(height: 12),

                ListTile(
                  tileColor: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  leading: const Icon(Icons.notifications_active, color: AppColors.yellow),
                  title: const Text('Send Push Notification'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminNotifications()),
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statCard(String title, dynamic value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppColors.yellow, size: 28),
          Text(
            '${value ?? 0}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }
}