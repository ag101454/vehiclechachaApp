import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:convert';

import '../../models/guide.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

class GuideDetailScreen extends StatefulWidget {
  final String slug;
  final Guide? initialGuide;

  const GuideDetailScreen({super.key, required this.slug, this.initialGuide});

  @override
  State<GuideDetailScreen> createState() => _GuideDetailScreenState();
}

class _GuideDetailScreenState extends State<GuideDetailScreen> {
  late Future<Guide> _future;
  final ScrollController _scrollController = ScrollController();
  double _readingProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _load();

    _scrollController.addListener(() {
      if (_scrollController.position.maxScrollExtent > 0) {
        setState(() {
          _readingProgress = _scrollController.offset / _scrollController.position.maxScrollExtent;
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _load() {
    final api = context.read<ApiService>();
    final idToTrack = widget.initialGuide?.id ?? widget.slug;

    api.trackGuideView(idToTrack).catchError((e) {
      debugPrint("Failed to track view: $e");
    });

    if (widget.initialGuide != null) {
      _future = Future.value(widget.initialGuide);
    } else {
      _future = api.getGuideDetails(widget.slug);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.black.withValues(alpha: 0.6),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.black.withValues(alpha: 0.6),
              child: IconButton(
                icon: const Icon(Icons.share, color: Colors.white),
                onPressed: () {
                  final guide = widget.initialGuide;
                  if (guide != null) {
                    Share.share('Read this amazing guide on VehicleChacha: ${guide.title}');
                  }
                },
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: _readingProgress,
            backgroundColor: Colors.transparent,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.yellow),
            minHeight: 3,
          ),
        ),
      ),
      body: FutureBuilder<Guide>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.yellow));
          }
          if (snap.hasError || !snap.hasData) {
            return Center(child: Text('Error loading guide: ${snap.error}'));
          }

          final guide = snap.data!;

          // Parse Quill Content safely
          quill.Document doc;
          try {
            final jsonContent = jsonDecode(guide.content);
            doc = quill.Document.fromJson(jsonContent);
          } catch (e) {
            // Fallback if content is plain text or invalid JSON
            doc = quill.Document()..insert(0, guide.content);
          }

          final controller = quill.QuillController(
            document: doc,
            selection: const TextSelection.collapsed(offset: 0),
            readOnly: true,
          );

          return ResponsiveContent(
            child: ListView(
              controller: _scrollController,
              padding: EdgeInsets.zero,
              children: [
                _buildHeroImage(guide),

                Transform.translate(
                  offset: const Offset(0, -30),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guide.title,
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.yellow,
                              child: Icon(Icons.person, size: 20, color: Colors.black),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Chacha Team', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text(
                                  '${guide.category.toUpperCase()} • ${guide.views} views',
                                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),

                        // Adsterra Ad Slot
                        Container(
                          height: 100,
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Center(
                            child: Text('Advertisement', style: TextStyle(color: AppColors.textMuted, fontSize: 12, letterSpacing: 1)),
                          ),
                        ),

                        // --- RICH TEXT CONTENT RENDERER ---
                        quill.QuillEditor.basic(
                          controller: controller,
                          config: quill.QuillEditorConfig(
                            padding: EdgeInsets.zero,
                            showCursor: false,
                            enableInteractiveSelection: true,
                            // This allows links to be clickable and open the browser
                            onLaunchUrl: (url) async {
                              // Handle link clicks here if needed
                            },
                          ),
                        ),

                        const SizedBox(height: 60),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroImage(Guide guide) {
    return SizedBox(
      height: 350,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (guide.imageUrl != null && guide.imageUrl!.isNotEmpty)
            CachedNetworkImage(
              imageUrl: guide.imageUrl!,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.card),
              errorWidget: (_, __, ___) => Container(color: AppColors.card),
            )
          else
            Container(color: AppColors.card),

          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.3),
                  AppColors.background,
                ],
                stops: const [0.4, 0.7, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}