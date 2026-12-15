import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoom {
  final String id;
  final String name;
  final String? imageUrl;
  final int memberCount;

  ChatRoom({
    required this.id,
    required this.name,
    this.imageUrl,
    this.memberCount = 0,
  });
}

class ChatMessage {
  final String id;
  final String text;
  final String senderName;
  final bool isAdmin;
  final bool isPinned;
  final DateTime createdAt;
  final String? imageUrl;

  ChatMessage({
    required this.id,
    required this.text,
    required this.senderName,
    this.isAdmin = false,
    this.isPinned = false,
    required this.createdAt,
    this.imageUrl,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate = DateTime.now();
    if (json['createdAt'] is Timestamp) {
      parsedDate = (json['createdAt'] as Timestamp).toDate();
    }

    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      senderName: (json['senderName'] ?? 'User').toString(),
      isAdmin: json['isAdmin'] == true,
      isPinned: json['isPinned'] == true,
      createdAt: parsedDate,
      imageUrl: json['imageUrl']?.toString(),
    );
  }
}