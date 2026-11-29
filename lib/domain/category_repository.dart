import 'model/category.dart';

abstract interface class CategoryRepository {
  /// Archived categories included (after the active ones), in the display
  /// order chosen by the user.
  Stream<List<Category>> watchAll();
  Future<void> upsert(Category category);

  /// Stores [ids] as the new display order, in one transaction.
  Future<void> reorder(List<String> ids);

  Future<Category?> getById(String id);
}
