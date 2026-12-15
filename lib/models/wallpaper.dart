class Wallpaper {
  final String id;
  final String title;
  final String imageUrl;
  final String deviceType; // 'mobile' or 'laptop'

  Wallpaper({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.deviceType,
  });

  factory Wallpaper.fromJson(Map<String, dynamic> json) {
    return Wallpaper(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? 'Wallpaper').toString(),
      imageUrl: (json['imageUrl'] ?? json['url'] ?? '').toString(),
      deviceType: (json['device'] ?? json['deviceType'] ?? 'mobile').toString().toLowerCase(),
    );
  }
}