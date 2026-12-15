import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';
import 'dart:typed_data';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

import 'package:flutter/material.dart';
class AdminGuideEditor extends StatefulWidget {
  final Map<String, dynamic>? guide;
  const AdminGuideEditor({super.key, this.guide});

  @override
  State<AdminGuideEditor> createState() => _AdminGuideEditorState();
}

class _AdminGuideEditorState extends State<AdminGuideEditor> {
  final _titleCtrl = TextEditingController();
  final _slugCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _excerptCtrl = TextEditingController();

  late quill.QuillController _quillController;
  final _focusNode = FocusNode();
  final _scrollController = ScrollController();
  bool _loading = false;

  // Image Management
  final List<Uint8List> _imageBytes = [];
  final List<String> _imageUrls = [];

  @override
  void initState() {
    super.initState();

    if (widget.guide != null) {
      _titleCtrl.text = widget.guide!['title'] ?? '';
      _slugCtrl.text = widget.guide!['slug'] ?? '';
      _categoryCtrl.text = widget.guide!['category'] ?? '';
      _excerptCtrl.text = widget.guide!['excerpt'] ?? '';

      // Load existing images if editing
      if (widget.guide!['imageUrls'] != null) {
        _imageUrls.addAll(List<String>.from(widget.guide!['imageUrls']));
      }

      final content = widget.guide!['content']?.toString() ?? '';
      if (content.isNotEmpty) {
        try {
          final doc = quill.Document.fromJson(jsonDecode(content));
          _quillController = quill.QuillController(
            document: doc,
            selection: const TextSelection.collapsed(offset: 0),
          );
        } catch (_) {
          _quillController = quill.QuillController(
            document: quill.Document()..insert(0, content),
            selection: const TextSelection.collapsed(offset: 0),
          );
        }
      } else {
        _quillController = quill.QuillController(
          document: quill.Document(),
          selection: const TextSelection.collapsed(offset: 0),
        );
      }
    } else {
      _quillController = quill.QuillController(
        document: quill.Document(),
        selection: const TextSelection.collapsed(offset: 0),
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _slugCtrl.dispose();
    _categoryCtrl.dispose();
    _excerptCtrl.dispose();
    _quillController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(int index) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    setState(() {
      if (_imageBytes.length > index) {
        _imageBytes[index] = bytes;
      } else {
        _imageBytes.add(bytes);
      }
    });
  }

  Future<void> _save() async {
    if (_titleCtrl.text.isEmpty || _slugCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and Slug are required.')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final api = context.read<ApiService>();
      final List<String> finalImages = List.from(_imageUrls);

      // 1. Upload any newly picked images to Cloudinary
      for (int i = 0; i < _imageBytes.length; i++) {
        final url = await api.uploadImage(_imageBytes[i], 'guide_${DateTime.now().millisecondsSinceEpoch}_$i.jpg');
        finalImages.add(url);
      }

      // 2. Prepare the content
      final deltaJson = jsonEncode(_quillController.document.toDelta().toJson());

      final data = {
        'title': _titleCtrl.text.trim(),
        'slug': _slugCtrl.text.trim(),
        'category': _categoryCtrl.text.trim(),
        'excerpt': _excerptCtrl.text.trim(),
        'content': deltaJson,
        'imageUrls': finalImages, // Save the images
        'imageUrl': finalImages.isNotEmpty ? finalImages.first : '', // Main cover image
      };

      // 3. Save to Firestore
      if (widget.guide == null) {
        await api.createGuide(data);
      } else {
        await api.updateGuide(widget.guide!['id'].toString(), data);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.guide == null ? 'New Guide' : 'Edit Guide'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save', style: TextStyle(color: AppColors.yellow, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: SingleChildScrollView(
          padding: context.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- IMAGE UPLOAD SECTION ---
              const Text('Cover Images (Max 3)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                children: List.generate(3, (index) {
                  final hasBytes = _imageBytes.length > index;
                  final hasUrl = _imageUrls.length > index;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _pickImage(index),
                      child: Container(
                        height: 100,
                        margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                          image: hasBytes
                              ? DecorationImage(image: MemoryImage(_imageBytes[index]), fit: BoxFit.cover)
                              : hasUrl
                              ? DecorationImage(image: CachedNetworkImageProvider(_imageUrls[index]), fit: BoxFit.cover)
                              : null,
                        ),
                        child: (!hasBytes && !hasUrl)
                            ? const Icon(Icons.add_a_photo, color: AppColors.textMuted)
                            : null,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),

              // --- TEXT FIELDS ---
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Guide Title', hintText: 'e.g. Top 5 Family Cars'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _slugCtrl,
                decoration: const InputDecoration(labelText: 'Slug (URL)', hintText: 'e.g. top-5-family-cars'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _categoryCtrl,
                decoration: const InputDecoration(labelText: 'Category', hintText: 'e.g. Buying Guide'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _excerptCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Short Excerpt', hintText: 'Brief summary of the guide'),
              ),
              const SizedBox(height: 24),

              // --- RICH TEXT EDITOR ---
              const Text('Content', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    quill.QuillSimpleToolbar(
                      controller: _quillController,
                      config: const quill.QuillSimpleToolbarConfig(
                        showFontFamily: false,
                        showFontSize: false,
                        showSearchButton: false,
                        showSubscript: false,
                        showSuperscript: false,
                        showIndent: false,
                        showInlineCode: false,
                        showCodeBlock: false,
                        showListCheck: false,
                        multiRowsDisplay: false,
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: quill.QuillEditor.basic(
                        controller: _quillController,
                        focusNode: _focusNode,
                        scrollController: _scrollController,
                        config: const quill.QuillEditorConfig(
                          placeholder: 'Write your amazing guide here...',
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }
}