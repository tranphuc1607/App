import '../models/category_model.dart';
import '../models/product_model.dart';
import 'api_client.dart';

/// Một trang sản phẩm kèm thông tin phân trang.
/// Cần tổng số món để hiển thị đúng ("24 món" thay vì "20 món" - số đã tải),
/// và cần biết còn trang sau hay không để nạp thêm khi cuộn.
class ProductPage {
  final List<Product> items;
  final int totalElements;
  final bool last;

  const ProductPage({
    required this.items,
    required this.totalElements,
    required this.last,
  });
}

/// Service gọi API danh mục và sản phẩm
class ProductService {
  final _dio = ApiClient().dio;

  // ============== CATEGORY ==============

  /// GET /categories - Lấy tất cả danh mục
  Future<List<Category>> getCategories() async {
    final response = await _dio.get('/categories');
    final List<dynamic> data = response.data['data'] as List<dynamic>;
    return data.map((e) => Category.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ============== PRODUCT ==============

  /// GET /products - Lấy tất cả sản phẩm (có thể lọc)
  /// [categoryId] - lọc theo danh mục
  /// [keyword] - tìm kiếm theo tên
  /// [page], [size] - phân trang
  Future<ProductPage> getProducts({
    int? categoryId,
    String? keyword,
    int page = 0,
    int size = 20,
  }) async {
    final Map<String, dynamic> params = {
      'page': page,
      'size': size,
    };
    if (categoryId != null) params['categoryId'] = categoryId;
    if (keyword != null && keyword.isNotEmpty) params['keyword'] = keyword;

    final response = await _dio.get('/products', queryParameters: params);
    final pageData = response.data['data'] as Map<String, dynamic>;
    final List<dynamic> content = pageData['content'] as List<dynamic>;
    return ProductPage(
      items: content
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalElements: (pageData['totalElements'] as num?)?.toInt() ?? content.length,
      last: pageData['last'] as bool? ?? true,
    );
  }

  /// GET /products/{id} - Lấy chi tiết 1 sản phẩm
  Future<Product> getProductById(int id) async {
    final response = await _dio.get('/products/$id');
    return Product.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// GET /products?keyword=... - Tìm kiếm
  Future<List<Product>> searchProducts(String keyword) async {
    final page = await getProducts(keyword: keyword, size: 50);
    return page.items;
  }
}
