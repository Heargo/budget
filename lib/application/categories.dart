import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/model/category.dart';
import '../domain/model/color_ref.dart';
import '../domain/money.dart';
import 'providers.dart';

const _uuid = Uuid();

/// Cents of a free-typed euro amount ("150,5", "150.5"); null when empty or
/// not a positive number.
int? parseBudgetCents(String? input) {
  final cents = parseEuroCents(input ?? '');
  return cents != null && cents > 0 ? cents : null;
}

/// Creates a category and returns it. [monthlyBudget] is the raw input
/// ("150,5"); empty or null means no budget, and income has none.
Future<Category> createCategory(
  Ref ref, {
  required CategoryType type,
  required String name,
  required String iconId,
  required ColorRef colorRef,
  String? monthlyBudget,
}) async {
  final cents = type == CategoryType.expense
      ? parseBudgetCents(monthlyBudget)
      : null;
  final category = Category(
    id: _uuid.v4(),
    type: type,
    name: name.trim(),
    iconId: iconId,
    colorRef: colorRef,
    monthlyBudget: cents == null ? null : Money(cents),
    archived: false,
  );
  await ref.read(categoryRepositoryProvider).upsert(category);
  return category;
}

Future<Category> _find(Ref ref, String id) async {
  final c = await ref.read(categoryRepositoryProvider).getById(id);
  if (c == null) throw CategoryNotFound(id);
  return c;
}

/// Rewrites a category. Throws [CategoryTypeLocked] when [type] differs and
/// the category already has operations; nothing is written then.
Future<Category> updateCategory(
  Ref ref, {
  required String id,
  required CategoryType type,
  required String name,
  required String iconId,
  required ColorRef colorRef,
  String? monthlyBudget,
}) async {
  final current = await _find(ref, id);
  if (type != current.type) {
    final used = await ref.read(transactionRepositoryProvider).hasCategory(id);
    if (used) throw CategoryTypeLocked(id);
  }
  final cents = type == CategoryType.expense
      ? parseBudgetCents(monthlyBudget)
      : null;
  final updated = Category(
    id: id,
    type: type,
    name: name.trim(),
    iconId: iconId,
    colorRef: colorRef,
    monthlyBudget: cents == null ? null : Money(cents),
    archived: current.archived,
  );
  await ref.read(categoryRepositoryProvider).upsert(updated);
  return updated;
}

/// Sets the monthly budget of a category; null removes it.
Future<void> setCategoryMonthlyBudget(Ref ref, String id, Money? budget) async {
  final c = await _find(ref, id);
  await ref
      .read(categoryRepositoryProvider)
      .upsert(
        Category(
          id: c.id,
          type: c.type,
          name: c.name,
          iconId: c.iconId,
          colorRef: c.colorRef,
          monthlyBudget: budget,
          archived: c.archived,
        ),
      );
}

/// Hides a category from the entry list; its operations and statistics stay.
Future<void> archiveCategory(Ref ref, String id) async {
  final c = await _find(ref, id);
  await ref
      .read(categoryRepositoryProvider)
      .upsert(
        Category(
          id: c.id,
          type: c.type,
          name: c.name,
          iconId: c.iconId,
          colorRef: c.colorRef,
          monthlyBudget: c.monthlyBudget,
          archived: true,
        ),
      );
}

/// Stores [ids] as the display order of one type of categories.
Future<void> reorderCategories(Ref ref, List<String> ids) =>
    ref.read(categoryRepositoryProvider).reorder(ids);

/// Gives the UI a `Ref` to hand to use cases such as [createCategory].
final useCaseRefProvider = Provider<Ref>((ref) => ref);
