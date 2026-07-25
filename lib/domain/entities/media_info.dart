class MediaInfo {
  final String id;
  final String username;
  final String thumbnailUrl;
  final String mediaUrl;
  final MediaType type;
  final String caption;
  final DateTime timestamp;
  final List<CarouselItem>? children;

  MediaInfo({
    required this.id,
    required this.username,
    required this.thumbnailUrl,
    required this.mediaUrl,
    required this.type,
    required this.caption,
    required this.timestamp,
    this.children,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'thumbnailUrl': thumbnailUrl,
      'mediaUrl': mediaUrl,
      'type': type.name,
      'caption': caption,
      'timestamp': timestamp.toIso8601String(),
      if (children != null) 'children': children!.map((c) => c.toJson()).toList(),
    };
  }

  factory MediaInfo.fromJson(Map<String, dynamic> json) {
    return MediaInfo(
      id: json['id'] as String,
      username: json['username'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String,
      mediaUrl: json['mediaUrl'] as String,
      type: MediaType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MediaType.post,
      ),
      caption: json['caption'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      children: json['children'] != null 
          ? (json['children'] as List).map((c) => CarouselItem.fromJson(c)).toList()
          : null,
    );
  }
}

class CarouselItem {
  final String mediaUrl;
  final MediaType type;
  final String thumbnailUrl;

  CarouselItem({
    required this.mediaUrl,
    required this.type,
    required this.thumbnailUrl,
  });

  Map<String, dynamic> toJson() {
    return {
      'mediaUrl': mediaUrl,
      'type': type.name,
      'thumbnailUrl': thumbnailUrl,
    };
  }

  factory CarouselItem.fromJson(Map<String, dynamic> json) {
    return CarouselItem(
      mediaUrl: json['mediaUrl'] as String,
      type: MediaType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MediaType.post,
      ),
      thumbnailUrl: json['thumbnailUrl'] as String,
    );
  }
}

enum MediaType {
  post,
  video,
  reel,
}
