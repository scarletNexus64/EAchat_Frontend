
class Post {
  final String id;
  final List<PostImage> images;
  final bool isPremium;
  final bool isLoaded;
  final String authorName;
  final String authorAvatar;
  final DateTime publishedAt;
  final List<Comment> comments;
  final int commentCount;
  final int likes;
  final bool isLiked;
  final bool isSaved;
  final String topLikerName;
  final Comment? latestComment;

  Post({
    required this.id,
    required this.images,
    required this.isPremium,
    this.isLoaded = false,
    required this.authorName,
    required this.authorAvatar,
    required this.publishedAt,
    this.comments = const [],
    this.commentCount = 0,
    this.likes = 0,
    this.isLiked = false,
    this.isSaved = false,
    this.topLikerName = '',
    this.latestComment,
  });

  String get thumbnailUrl => images.first.imageUrl;
  bool get hasMultipleImages => images.length > 1;
  int get imageCount => images.length;

  Post copyWith({bool? isLoaded}) {
    return Post(
      id: id,
      images: images,
      isPremium: isPremium,
      isLoaded: isLoaded ?? this.isLoaded,
      authorName: authorName,
      authorAvatar: authorAvatar,
      publishedAt: publishedAt,
    );
  }
}

class Comment {
  final String id;
  final String content;
  final String authorName;
  final String authorAvatar;
  final DateTime createdAt;
  final int likes;
  final bool isLiked;

  Comment({
    required this.id,
    required this.content,
    required this.authorName,
    required this.authorAvatar,
    required this.createdAt,
    this.likes = 0,
    this.isLiked = false,
  });
}

class PostImage {
  final String id;
  final String imageUrl;
  final String description;
  final DateTime createdAt;

  PostImage({
    required this.id,
    required this.imageUrl,
    required this.description,
    required this.createdAt,
  });
}

class UserProfile {
  final String name;
  final String bio;
  final String memberSince;
  final String location;
  final Map<String, double> coordinates;

  UserProfile({
    required this.name,
    required this.bio,
    required this.memberSince,
    required this.location,
    required this.coordinates,
  });
}
