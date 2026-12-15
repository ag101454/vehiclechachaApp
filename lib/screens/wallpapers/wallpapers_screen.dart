import 'dart:ui'; // <-- REQUIRED FOR ImageFilter.blur
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loading_view.dart';

class WallpapersScreen extends StatefulWidget {
  const WallpapersScreen({super.key});
  @override
  State<WallpapersScreen> createState() => _WallpapersScreenState();
}

class _WallpapersScreenState extends State<WallpapersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallpapers'),
        centerTitle: false,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.yellow,
          labelColor: AppColors.yellow,
          unselectedLabelColor: AppColors.textMuted,
          tabs: const [
            Tab(text: 'Mobile (9:16)'),
            Tab(text: 'Laptop (16:9)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _WallpaperGrid(device: 'mobile'),
          _WallpaperGrid(device: 'laptop'),
        ],
      ),
    );
  }
}

class _WallpaperGrid extends StatefulWidget {
  final String device;
  const _WallpaperGrid({required this.device});

  @override
  State<_WallpaperGrid> createState() => _WallpaperGridState();
}

class _WallpaperGridState extends State<_WallpaperGrid> with AutomaticKeepAliveClientMixin {
  late Future<List<dynamic>> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getWallpapers(device: widget.device);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      onRefresh: () async {
        setState(_load);
        await _future;
      },
      color: AppColors.yellow,
      backgroundColor: AppColors.card,
      child: ResponsiveContent(
        child: FutureBuilder<List<dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const AppLoadingView(lines: 4);
            }
            if (snap.hasError) {
              return AppErrorView(error: snap.error, onRetry: () => setState(_load));
            }

            final wallpapers = snap.data ?? [];
            if (wallpapers.isEmpty) {
              return const Center(child: Text('No wallpapers found.', style: TextStyle(color: AppColors.textMuted)));
            }

            return LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth < 400 ? 2 : (c.maxWidth < 800 ? 3 : 4);

                return MasonryGridView.count(
                  padding: context.pagePadding,
                  crossAxisCount: cols,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  itemCount: wallpapers.length,
                  itemBuilder: (context, i) {
                    final w = wallpapers[i];
                    return _WallpaperCard(wallpaper: w);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _WallpaperCard extends StatelessWidget {
  final dynamic wallpaper;
  const _WallpaperCard({required this.wallpaper});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FullScreenWallpaper(
              imageUrl: wallpaper['imageUrl'],
              title: wallpaper['title'] ?? 'Wallpaper',
            ),
          ),
        );
      },
      child: Hero(
        tag: wallpaper['imageUrl'],
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: CachedNetworkImage(
            imageUrl: wallpaper['imageUrl'] ?? '',
            fit: BoxFit.cover,
            placeholder: (_, __) => AspectRatio(
              aspectRatio: 9 / 16,
              child: Container(color: AppColors.background),
            ),
            errorWidget: (_, __, ___) => const AspectRatio(
              aspectRatio: 9 / 16,
              child: Icon(Icons.broken_image, color: AppColors.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

// --- FULL SCREEN PREVIEW SCREEN ---
class FullScreenWallpaper extends StatefulWidget {
  final String imageUrl;
  final String title;

  const FullScreenWallpaper({super.key, required this.imageUrl, required this.title});

  @override
  State<FullScreenWallpaper> createState() => _FullScreenWallpaperState();
}

class _FullScreenWallpaperState extends State<FullScreenWallpaper> {
  bool _isDownloading = false;

  Future<void> _downloadImage() async {
    setState(() => _isDownloading = true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Downloading...'), duration: Duration(seconds: 1)),
    );

    try {
      final response = await http.get(Uri.parse(widget.imageUrl));

      final result = await ImageGallerySaverPlus.saveImage(
        response.bodyBytes,
        name: widget.title.replaceAll(' ', '_'),
        quality: 100,
      );

      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved to Gallery!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // 1. Blurred Background
          Positioned.fill(
            child: CachedNetworkImage(
              imageUrl: widget.imageUrl,
              fit: BoxFit.cover,
              color: Colors.black.withValues(alpha: 0.5),
              colorBlendMode: BlendMode.darken,
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(color: Colors.black.withValues(alpha: 0.3)),
            ),
          ),

          // 2. Interactive Image
          Center(
            child: Hero(
              tag: widget.imageUrl,
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 1.0,
                maxScale: 4.0,
                child: CachedNetworkImage(
                  imageUrl: widget.imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const Center(child: CircularProgressIndicator(color: AppColors.yellow)),
                ),
              ),
            ),
          ),

          // 3. Floating Download Button
          Positioned(
            bottom: 40, left: 24, right: 24,
            child: SafeArea(
              child: ElevatedButton.icon(
                onPressed: _isDownloading ? null : _downloadImage,
                icon: _isDownloading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.download),
                label: Text(_isDownloading ? 'Saving...' : 'Download Wallpaper'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.yellow,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}