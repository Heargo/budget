import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/person.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const hugo = Person(id: 'person-hugo', name: 'Hugo');
const lea = Person(id: 'person-lea', name: 'Léa');

/// [a] with [people] as its two persons, [me] being this phone's.
Account withPeople(Account a, List<Person> people, String me) => Account(
  id: a.id,
  name: a.name,
  shortName: a.shortName,
  number: a.number,
  kind: a.kind,
  colorRef: a.colorRef,
  openingBalance: a.openingBalance,
  bankAccountUid: a.bankAccountUid,
  monthlyBudget: a.monthlyBudget,
  people: people,
  myPersonId: me,
);

/// Gives the demo's joint account its two persons, Hugo (« Moi ») and Léa.
Future<void> setJointPeople(AppDatabase db) async {
  final accounts = DriftAccountRepository(db);
  final joint = (await accounts.getById(DemoData.jointAccountId))!;
  await accounts.update(withPeople(joint, const [hugo, lea], hugo.id));
}

/// Sets the person of the stored transaction [id].
Future<void> setPersonOf(AppDatabase db, String id, String personId) async {
  final transactions = DriftTransactionRepository(db);
  final t = (await transactions.getById(id))!;
  await transactions.update(
    Transaction(
      id: t.id,
      accountId: t.accountId,
      date: t.date,
      amount: t.amount,
      categoryId: t.categoryId,
      label: t.label,
      source: t.source,
      transferId: t.transferId,
      scheduledPaymentId: t.scheduledPaymentId,
      bankReference: t.bankReference,
      personId: personId,
    ),
  );
}

/// The « Fait par » badge of a list row, for [name].
Finder doneBy(String name) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == 'Fait par $name',
);

/// Any « Fait par » badge.
final anyDoneBy = find.byWidgetPredicate(
  (w) =>
      w is Semantics && (w.properties.label?.startsWith('Fait par ') ?? false),
);
