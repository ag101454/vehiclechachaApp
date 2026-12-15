import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/guide.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'admin_guide_editor.dart';

class AdminGuidesList extends StatefulWidget {
  const AdminGuidesList({super.key});
  @override
  State<AdminGuidesList> createState() => _AdminGuidesListState();
}

class _AdminGuidesListState extends State<AdminGuidesList> {
  late Future<List<Guide>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getGuidesList();
  }

  Future<void> _deleteGuide(String id, String title) async {
    // 1. Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Delete Guide?'),
        content: Text('Are you sure you want to delete "$title"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. Delete from Firestore
    try {
      await context.read<ApiService>().deleteGuide(id);
      if (mounted) {
        setState(_load);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Guide deleted successfully'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Guides')),
      body: ResponsiveContent(
        child: FutureBuilder<List<Guide>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.yellow));
            }
            final guides = snap.data ?? [];
            if (guides.isEmpty) {
              return const Center(child: Text('No guides found.', style: TextStyle(color: AppColors.textMuted)));
            }

            return ListView.separated(
              padding: context.pagePadding,
              itemCount: guides.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final g = guides[i];
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: g.imageUrl != null && g.imageUrl!.isNotEmpty
                          ? CachedNetworkImage(imageUrl: g.imageUrl!, width: 60, height: 60, fit: BoxFit.cover)
                          : Container(
                          width: 60, height: 60,
                          color: AppColors.background,
                          child: const Icon(Icons.menu_book, color: AppColors.textMuted)
                      ),
                    ),
                    title: Text(g.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${g.category} • ${g.views} views'),

                    // 3. EXPLICIT EDIT & DELETE BUTTONS
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: AppColors.yellow),
                          onPressed: () async {
                            final guideMap = {
                              'id': g.id,
                              'title': g.title,
                              'slug': g.slug,
                              'category': g.category,
                              'excerpt': g.excerpt,
                              'content': g.content,
                              'imageUrl': g.imageUrl,
                            };
                            final updated = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => AdminGuideEditor(guide: guideMap)),
                            );
                            if (updated == true) setState(_load);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: AppColors.danger),
                          onPressed: () => _deleteGuide(g.id, g.title),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}