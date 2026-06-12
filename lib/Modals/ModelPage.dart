class PostModel {
  final String username;
  final String userImage;
  final String postImage;
  final String caption;
  int likes;
  bool isLiked;

  PostModel({
    required this.username,
    required this.userImage,
    required this.postImage,
    required this.caption,
    required this.likes,
    this.isLiked = false,
  });
}