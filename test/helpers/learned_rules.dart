import 'package:budget/data/db/database.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:drift/drift.dart' show Value;

/// Stores [rule] straight in [db]: nothing in the app creates a learned rule
/// any more, the existing ones are only read.
Future<void> insertRule(AppDatabase db, LearnedRule rule) => db
    .into(db.learnedRules)
    .insertOnConflictUpdate(
      LearnedRulesCompanion(
        pattern: Value(rule.pattern),
        categoryId: Value(rule.categoryId),
      ),
    );
