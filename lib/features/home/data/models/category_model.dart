import 'store_model.dart';

class CategoryModel {
  final int id;
  final int? parentId;
  final int level;
  final String name;
  final String slug;
  final String? icon;
  final String? imageUrl;
  final bool hasChildren;
  final List<StoreModel> stores;

  const CategoryModel({
    required this.id,
    this.parentId,
    required this.level,
    required this.name,
    required this.slug,
    this.icon,
    this.imageUrl,
    required this.hasChildren,
    this.stores = const [],
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final storesRaw = json['stores'];
    final List<StoreModel> storeList = [];

    if (storesRaw is Map) {
      storesRaw.forEach((slug, value) {
        if (value is Map<String, dynamic>) {
          storeList.add(StoreModel.fromCategoryStore(slug as String, value));
        }
      });
    }

    return CategoryModel(
      id: json['id'] as int,
      parentId: json['parent_id'] as int?,
      level: (json['level'] as int?) ?? 1,
      name: (json['name'] ?? '') as String,
      slug: (json['slug'] ?? '') as String,
      icon: json['icon'] as String?,
      imageUrl: json['image_url'] as String?,
      hasChildren: (json['has_children'] as bool?) ?? false,
      stores: storeList,
    );
  }

  /// All unique store slugs inside this category
  List<String> get storeSlugs => stores.map((s) => s.slug).toList();

  bool get hasStores => stores.isNotEmpty;

  CategoryModel copyWith({List<StoreModel>? stores}) {
    return CategoryModel(
      id: id,
      parentId: parentId,
      level: level,
      name: name,
      slug: slug,
      icon: icon,
      imageUrl: imageUrl,
      hasChildren: hasChildren,
      stores: stores ?? this.stores,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

List<CategoryModel> parseCategoriesResponse(List<dynamic> data) {
  return data
      .whereType<Map<String, dynamic>>()
      .map(CategoryModel.fromJson)
      .toList();
}
