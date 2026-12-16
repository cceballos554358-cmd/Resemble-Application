class CategoryModel {
  final String categoryId;
  final String categoryName;
  final String description;
  final String? imageUrl;
  final String? iconName;
  final bool isActive;

  CategoryModel({
    required this.categoryId,
    required this.categoryName,
    this.description = '',
    this.imageUrl,
    this.iconName,
    this.isActive = true,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> data, String id) {
    return CategoryModel(
      categoryId: id,
      categoryName: data['categoryName'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String?,
      iconName: data['iconName'] as String?,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'categoryId': categoryId,
      'categoryName': categoryName,
      'description': description,
      'imageUrl': imageUrl,
      'iconName': iconName,
      'isActive': isActive,
    };
  }
}
