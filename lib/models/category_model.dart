/// Model Category - tương ứng với CategoryResponse từ Spring Boot
class Category {
  final int id;
  final String name;
  final String? description;
  final String? imageUrl;
  final bool active;

  const Category({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.active,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      active: json['active'] as bool? ?? true,
    );
  }
}
