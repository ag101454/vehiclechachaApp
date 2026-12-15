import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

class AdminWallpapers extends StatefulWidget {
  const AdminWallpapers({super.key});
  @override
  State<AdminWallpapers> createState() => _AdminWallpapersState();
}

class _AdminWallpapersState extends State<AdminWallpapers> {
  late Future<List<dynamic>> _future;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getWallpapers();
  }

  Future<void> _uploadWallpaper(String deviceType) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;

    setState(() => _isUploading = true);

    try {
      final bytes = await file.readAsBytes();
      final api = context.read<ApiService>();

      // 1. Upload to Cloudinary
      final imageUrl = await api.uploadImage(bytes, 'wallpaper_${DateTime.now().millisecondsSinceEpoch}.jpg');

      // 2. Save to Firestore
      await api.createWallpaper({
        'title': 'New Wallpaper',
        'imageUrl': imageUrl,
        'deviceType': deviceType,
      });

      if (mounted) {
        setState(_load); // Refresh list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wallpaper uploaded!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _delete(String id) async {
    try {
      await context.read<ApiService>().deleteWallpaper(id);
      if (mounted) setState(_load);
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
      appBar: AppBar(title: const Text('Manage Wallpapers')),
      body: ResponsiveContent(
        child: Column(
          children: [
            if (_isUploading)
              const LinearProgressIndicator(color: AppColors.yellow),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isUploading ? null : () => _uploadWallpaper('mobile'),
                      icon: const Icon(Icons.phone_android),
                      label: const Text('Add Mobile (9:16)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isUploading ? null : () => _uploadWallpaper('laptop'),
                      icon: const Icon(Icons.laptop),
                      label: const Text('Add Laptop (16:9)'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.yellow));
                  }
                  final wallpapers = snap.data ?? [];
                  if (wallpapers.isEmpty) {
                    return const Center(child: Text('No wallpapers found.'));
                  }

                  return GridView.builder(
                    padding: context.pagePadding,
                    itemCount: wallpapers.length,
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      childAspectRatio: 0.8,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemBuilder: (context, i) {
                      final w = wallpapers[i];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: w['imageUrl'] ?? '',
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.white),
                              style: IconButton.styleFrom(backgroundColor: Colors.black54),
                              onPressed: () => _delete(w['id']),
                            ),
                          ),
                          Positioned(
                            bottom: 4,
                            left: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                (w['deviceType'] ?? 'mobile').toString().toUpperCase(),
                                style: const TextStyle(fontSize: 10, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}