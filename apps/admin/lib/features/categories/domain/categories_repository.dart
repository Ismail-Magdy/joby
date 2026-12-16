import 'category.dart';

abstract interface class CategoriesRepository {
  Future<List<Category>> fetchAll();

  /// An empty id creates a category. Names must be unique.
  Future<void> save(Category category);

  /// Jobs in a used category must move to [reassignTo] first.
  Future<void> delete(String id, {String? reassignTo});
}
