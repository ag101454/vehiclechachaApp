import 'package:cloud_firestore/cloud_firestore.dart';

class Guide {
  final String id;
  final String title;
  final String slug;
  final String excerpt;
  final String category;
  final int views;
  final String content;
  final String? imageUrl;
  final DateTime? createdAt;

  Guide({
    required this.id,
    required this.title,
    required this.slug,
    required this.excerpt,
    required this.category,
    required this.views,
    required this.content,
    this.imageUrl,
    this.createdAt,
  });

  factory Guide.fromJson(Map<String, dynamic> json) {
    // Handle Firestore Timestamp
    DateTime? parsedDate;
    if (json['createdAt'] is Timestamp) {
      parsedDate = (json['createdAt'] as Timestamp).toDate();
    } else if (json['createdAt'] != null) {
      parsedDate = DateTime.tryParse(json['createdAt'].toString());
    }

    return Guide(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled Guide').toString(),
      slug: (json['slug'] ?? '').toString(),
      excerpt: (json['excerpt'] ?? json['description'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      views: (json['views'] ?? 0) is int
          ? json['views']
          : int.tryParse(json['views']?.toString() ?? '0') ?? 0,
      content: (json['content'] ?? json['body'] ?? '').toString(),
      imageUrl: json['imageUrl']?.toString() ?? json['coverImage']?.toString(),
      createdAt: parsedDate,
    );
  }
}