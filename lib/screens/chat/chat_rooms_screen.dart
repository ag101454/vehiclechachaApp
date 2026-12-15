import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/chat.dart';
import '../../services/api_service.dart';
import '../../providers/user_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loading_view.dart';
import '../../widgets/name_prompt_sheet.dart';
import 'chat_room_screen.dart';

class ChatRoomsScreen extends StatefulWidget {
  const ChatRoomsScreen({super.key});
  @override
  State<ChatRoomsScreen> createState() => _ChatRoomsScreenState();
}

class _ChatRoomsScreenState extends State<ChatRoomsScreen> {
  late Future<List<ChatRoom>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getChatRoomsList();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final authProvider = context.watch<AuthProvider>();

    // ONLY SHOW PROMPT TO GUESTS WHO HAVEN'T SEEN IT
    if (!authProvider.isAdmin && userProvider.isLoaded && !userProvider.hasSeenChatPrompt) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          backgroundColor: AppColors.card,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          builder: (_) => const NamePromptSheet(),
        );
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Chats'),
        centerTitle: false,
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(_load);
            await _future;
          },
          color: AppColors.yellow,
          backgroundColor: AppColors.card,
          child: FutureBuilder<List<ChatRoom>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const AppLoadingView(lines: 5);
              }
              if (snap.hasError) {
                return AppErrorView(error: snap.error, onRetry: () => setState(_load));
              }

              final rooms = snap.data ?? [];
              if (rooms.isEmpty) {
                return const Center(
                  child: Text('No car chat rooms available yet.', style: TextStyle(color: AppColors.textMuted)),
                );
              }

              return ListView.separated(
                padding: context.pagePadding,
                itemCount: rooms.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  return _ModernChatRoomTile(room: room);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ModernChatRoomTile extends StatelessWidget {
  final ChatRoom room;
  const _ModernChatRoomTile({required this.room});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ChatRoomScreen(room: room)),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.background,
                    backgroundImage: room.imageUrl != null && room.imageUrl!.isNotEmpty
                        ? CachedNetworkImageProvider(room.imageUrl!)
                        : null,
                    child: room.imageUrl == null || room.imageUrl!.isEmpty
                        ? const Icon(Icons.directions_car, color: AppColors.yellow, size: 30)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.card, width: 3),
                      ),
                    ),
                  )
                ],
              ),
              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.group, size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          '${room.memberCount > 0 ? room.memberCount : "Be the first"} to chat',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Icon(Icons.chevron_right, color: AppColors.yellow),
            ],
          ),
        ),
      ),
    );
  }
}