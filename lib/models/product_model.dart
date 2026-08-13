/// Model Topping - tùy chọn thêm vào sản phẩm
class Topping {
  final int id;
  final String name;
  final double price;
  final bool active;

  const Topping({
    required this.id,
    required this.name,
    required this.price,
    required this.active,
  });

  factory Topping.fromJson(Map<String, dynamic> json) {
    return Topping(
      id: json['id'] as int,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      active: json['active'] as bool? ?? true,
    );
  }
}

/// Model ProductSize - các size của sản phẩm (S, M, L)
class ProductSize {
  final int id;
  final String sizeName;
  final double price;

  const ProductSize({
    required this.id,
    required this.sizeName,
    required this.price,
  });

  factory ProductSize.fromJson(Map<String, dynamic> json) {
    return ProductSize(
      id: json['id'] as int,
      sizeName: json['sizeName'] as String,
      price: (json['price'] as num).toDouble(),
    );
  }
}

/// Model Product - sản phẩm đồ uống
class Product {
  final int id;
  final int categoryId;
  final String categoryName;
  final String name;
  final String? description;
  final String? imageUrl;
  final bool active;
  final List<ProductSize> sizes;
  final List<Topping> toppings;
  final double? averageRating;
  final int reviewCount;

  /// Giá thấp nhất do API danh sách trả sẵn.
  /// GET /products trả 'minPrice' nhưng KHÔNG trả 'sizes';
  /// GET /products/{id} thì ngược lại - có 'sizes' nhưng không có 'minPrice'.
  final double? apiMinPrice;

  const Product({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    this.description,
    this.imageUrl,
    required this.active,
    required this.sizes,
    required this.toppings,
    this.averageRating,
    this.reviewCount = 0,
    this.apiMinPrice,
  });

  /// Giá thấp nhất (size nhỏ nhất).
  /// Ưu tiên giá trị API trả sẵn; nếu không có thì tự tính từ danh sách size.
  double get minPrice {
    if (apiMinPrice != null) return apiMinPrice!;
    if (sizes.isEmpty) return 0;
    return sizes.map((s) => s.price).reduce((a, b) => a < b ? a : b);
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int,
      categoryId: json['categoryId'] as int,
      categoryName: json['categoryName'] as String? ?? '',
      name: json['name'] as String,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      active: json['active'] as bool? ?? true,
      sizes: (json['sizes'] as List<dynamic>? ?? [])
          .map((e) => ProductSize.fromJson(e as Map<String, dynamic>))
          .toList(),
      toppings: (json['toppings'] as List<dynamic>? ?? [])
          .map((e) => Topping.fromJson(e as Map<String, dynamic>))
          .toList(),
      averageRating: json['averageRating'] != null
          ? (json['averageRating'] as num).toDouble()
          : null,
      reviewCount: json['reviewCount'] as int? ?? 0,
      apiMinPrice: json['minPrice'] != null
          ? (json['minPrice'] as num).toDouble()
          : null,
    );
  }
}
