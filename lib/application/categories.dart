import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/model/category.dart';
import '../domain/model/color_ref.dart';
import '../domain/money.dart';
import 'providers.dart';

const _uuid = Uuid();

/// Euros with up to two decimals, comma or dot ("150", "150,5", "150.50").
final _budgetPattern = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$');

/// Cents of a free-typed euro amount ("150,5", "150.5"); null when empty or
/// not a positive number.
int? parseBudgetCents(String? input) {
  final match = _budgetPattern.firstMatch((input ?? '').trim());
  if (match == null) return null;
  final euros = int.parse(match.group(1)!);
  final cents = int.parse((match.group(2) ?? '0').padRight(2, '0'));
  final total = euros * 100 + cents;
  return total > 0 ? total : null;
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

/// Gives the UI a `Ref` to hand to use cases such as [createCategory].
final useCaseRefProvider = Provider<Ref>((ref) => ref);
