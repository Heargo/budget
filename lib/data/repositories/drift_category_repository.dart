import 'package:drift/drift.dart';

import '../../domain/category_repository.dart';
import '../../domain/model/category.dart';
import '../../domain/model/color_ref.dart';
import '../../domain/money.dart';
import '../db/database.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Category>> watchAll() => _db
      .select(_db.categories)
      .watch()
      .map((rows) => rows.map(_toDomain).toList());

  @override
  Future<void> upsert(Category c) => _db
      .into(_db.categories)
      .insertOnConflictUpdate(
        CategoriesCompanion.insert(
          id: c.id,
          type: c.type.name,
          name: c.name,
          iconId: c.iconId,
          colorIndex: Value(c.colorRef.paletteIndex),
          colorArgb: Value(c.colorRef.argb),
          monthlyBudget: Value(c.monthlyBudget?.cents),
          archived: Value(c.archived),
        ),
      );

  @override
  Future<Category?> getById(String id) async {
    final row = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Category _toDomain(CategoryRow r) => Category(
    id: r.id,
    type: CategoryType.values.byName(r.type),
    name: r.name,
    iconId: r.iconId,
    colorRef: r.colorArgb != null
        ? ColorRef.custom(r.colorArgb!)
        : ColorRef.palette(r.colorIndex ?? 0),
    monthlyBudget: r.monthlyBudget == null ? null : Money(r.monthlyBudget!),
    archived: r.archived,
  );
}
