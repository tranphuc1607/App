/// Model Review - đánh giá sản phẩm
/// Alias: ReviewModel = Review (để dùng trong screen dễ hơn)
class ReviewModel {
  final int id;
  final int userId;
  final String userFullName;
  final int productId;
  final int rating;
  final String? comment;
  final String? createdAt;

  const ReviewModel({
    required this.id,
    required this.userId,
    required this.userFullName,
    required this.productId,
    required this.rating,
    this.comment,
    this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id'] as int,
      userId: json['userId'] as int,
      userFullName: json['userFullName'] as String? ?? 'Ẩn danh',
      productId: json['productId'] as int,
      rating: json['rating'] as int,
      comment: json['comment'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }
}

/// Alias để tương thích ngược nếu có code cũ dùng Review
typedef Review = ReviewModel;
