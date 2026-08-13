import '../models/review_model.dart';
import 'api_client.dart';

/// Service gọi API đánh giá sản phẩm
class ReviewService {
  final _dio = ApiClient().dio;

  /// GET /products/{productId}/reviews - Lấy đánh giá (public, không cần login)
  Future<List<ReviewModel>> getReviews(int productId) async {
    final response = await _dio.get('/products/$productId/reviews');
    final List<dynamic> data = response.data['data'] as List<dynamic>;
    return data.map((e) => ReviewModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Alias của getReviews để tương thích
  Future<List<ReviewModel>> getProductReviews(int productId) => getReviews(productId);

  /// POST /products/{productId}/reviews - Thêm đánh giá (cần đăng nhập)
  Future<ReviewModel> addReview({
    required int productId,
    required int rating,
    String? comment,
  }) async {
    final response = await _dio.post(
      '/products/$productId/reviews',
      data: {'rating': rating, 'comment': comment},
    );
    return ReviewModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /reviews/{reviewId} - Cập nhật đánh giá
  Future<ReviewModel> updateReview({
    required int reviewId,
    required int rating,
    String? comment,
  }) async {
    final response = await _dio.put(
      '/reviews/$reviewId',
      data: {'rating': rating, 'comment': comment},
    );
    return ReviewModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /reviews/{reviewId} - Xóa đánh giá
  Future<void> deleteReview(int reviewId) async {
    await _dio.delete('/reviews/$reviewId');
  }
}
