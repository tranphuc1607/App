import 'dart:async';

import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../services/api_client.dart';

/// Provider quản lý danh mục và sản phẩm
class ProductProvider extends ChangeNotifier {
  final _productService = ProductService();

  List<Category> _categories = [];
  List<Product> _products = [];
  List<Product> _searchResults = [];
  Product? _selectedProduct;

  bool _isLoadingCategories = false;
  bool _isLoadingProducts = false;
  bool _isSearching = false;
  String? _errorMessage;

  int? _selectedCategoryId;
  String _searchKeyword = '';

  // ===== Phân trang danh sách sản phẩm =====
  static const int _pageSize = 20;
  int _page = 0;
  int _totalProducts = 0;
  bool _isLast = true;
  bool _isLoadingMore = false;

  // ===== Chống gọi API mỗi lần gõ chữ khi tìm kiếm =====
  Timer? _searchDebounce;

  /// Đếm số lần gọi search để bỏ qua kết quả về muộn của lần gõ trước.
  /// Không có nó thì gõ nhanh sẽ bị kết quả cũ ghi đè lên kết quả mới.
  int _searchSeq = 0;

  List<Category> get categories => _categories;
  List<Product> get products => _products;
  List<Product> get searchResults => _searchResults;
  Product? get selectedProduct => _selectedProduct;
  bool get isLoadingCategories => _isLoadingCategories;
  bool get isLoadingProducts => _isLoadingProducts;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;
  int? get selectedCategoryId => _selectedCategoryId;
  String get searchKeyword => _searchKeyword;

  /// Tổng số món khớp bộ lọc trên server (không phải số đã tải về).
  int get totalProducts => _totalProducts;
  bool get hasMoreProducts => !_isLast;
  bool get isLoadingMore => _isLoadingMore;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  /// Tải danh mục
  Future<void> loadCategories() async {
    _isLoadingCategories = true;
    notifyListeners();
    try {
      _categories = await _productService.getCategories();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoadingCategories = false;
      notifyListeners();
    }
  }

  /// Tải trang đầu sản phẩm (tất cả hoặc theo danh mục)
  Future<void> loadProducts({int? categoryId}) async {
    _isLoadingProducts = true;
    _selectedCategoryId = categoryId;
    _errorMessage = null;
    _page = 0;
    notifyListeners();
    try {
      final result = await _productService.getProducts(
        categoryId: categoryId,
        page: 0,
        size: _pageSize,
      );
      _products = result.items;
      _totalProducts = result.totalElements;
      _isLast = result.last;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  /// Nạp thêm trang tiếp theo khi người dùng cuộn tới cuối danh sách.
  /// Trước đây chỉ tải đúng 20 món nên các món từ thứ 21 không cách nào xem được.
  Future<void> loadMoreProducts() async {
    if (_isLast || _isLoadingMore || _isLoadingProducts) return;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final result = await _productService.getProducts(
        categoryId: _selectedCategoryId,
        page: _page + 1,
        size: _pageSize,
      );
      _page += 1;
      _products = [..._products, ...result.items];
      _totalProducts = result.totalElements;
      _isLast = result.last;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Tải chi tiết sản phẩm
  Future<void> loadProductDetail(int productId) async {
    _isLoadingProducts = true;
    _selectedProduct = null;
    notifyListeners();
    try {
      _selectedProduct = await _productService.getProductById(productId);
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  /// Tìm kiếm có trễ 350ms: gõ "trà sữa" chỉ gọi API 1 lần thay vì 7 lần.
  /// Gọi hàm này từ onChanged của ô tìm kiếm.
  void searchDebounced(String keyword) {
    _searchKeyword = keyword;
    _searchDebounce?.cancel();

    if (keyword.trim().isEmpty) {
      _searchSeq++; // vô hiệu hoá mọi kết quả đang bay về
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    // Bật spinner ngay để người dùng thấy app đang phản hồi
    _isSearching = true;
    notifyListeners();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      search(keyword);
    });
  }

  /// Tìm kiếm ngay, không chờ. Dùng khi người dùng bấm Enter.
  Future<void> search(String keyword) async {
    _searchDebounce?.cancel();
    _searchKeyword = keyword;
    if (keyword.trim().isEmpty) {
      _searchSeq++;
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    final seq = ++_searchSeq;
    _isSearching = true;
    notifyListeners();
    try {
      final results = await _productService.searchProducts(keyword);
      // Bỏ qua nếu người dùng đã gõ tiếp - kết quả này đã lỗi thời
      if (seq != _searchSeq) return;
      _searchResults = results;
    } catch (e) {
      if (seq != _searchSeq) return;
      _errorMessage = getErrorMessage(e);
    } finally {
      if (seq == _searchSeq) {
        _isSearching = false;
        notifyListeners();
      }
    }
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    _searchSeq++;
    _searchKeyword = '';
    _searchResults = [];
    _isSearching = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
