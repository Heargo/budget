import 'model/category.dart';

abstract interface class CategoryRepository {
  /// Archived categories included.
  Stream<List<Category>> watchAll();
  Future<void> upsert(Category category);

  Future<Category?> getById(String id);
}
