import '../money.dart';
import 'color_ref.dart';

enum CategoryType { expense, income }

class Category {
  const Category({
    required this.id,
    required this.type,
    required this.name,
    required this.iconId,
    required this.colorRef,
    this.monthlyBudget,
    required this.archived,
  });

  final String id;
  final CategoryType type;
  final String name;
  final String iconId;
  final ColorRef colorRef;
  final Money? monthlyBudget;
  final bool archived;
}
