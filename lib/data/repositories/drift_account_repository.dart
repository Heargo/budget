import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/account_repository.dart';
import '../../domain/model/account.dart';
import '../../domain/model/color_ref.dart';
import '../../domain/model/person.dart';
import '../../domain/money.dart';
import '../db/database.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Account>> watchAll() =>
      (_db.select(_db.accounts)..orderBy([
            (a) => OrderingTerm.asc(a.sortOrder),
            (a) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
          ]))
          .watch()
          .map((rows) => rows.map(_toDomain).toList());

  @override
  Stream<Money> watchBalance(String accountId) {
    return _db
        .customSelect(
          'SELECT a.opening_balance + COALESCE('
          '(SELECT SUM(t.amount) FROM transactions t '
          'WHERE t.account_id = a.id), 0) AS balance '
          'FROM accounts a WHERE a.id = ?1',
          variables: [Variable<String>(accountId)],
          readsFrom: {_db.accounts, _db.transactions},
        )
        .watch()
        .map(
          (rows) => rows.isEmpty
              ? const Money(0)
              : Money(rows.first.read<int>('balance')),
        );
  }

  @override
  Future<void> add(Account a) async {
    final last = await _db
        .customSelect(
          'SELECT COALESCE(MAX(sort_order), -1) AS m FROM accounts',
          readsFrom: {_db.accounts},
        )
        .getSingle();
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: a.id,
            name: a.name,
            shortName: a.shortName,
            number: a.number,
            kind: a.kind.name,
            colorIndex: Value(a.colorRef.paletteIndex),
            colorArgb: Value(a.colorRef.argb),
            openingBalance: a.openingBalance.cents,
            bankAccountUid: Value(a.bankAccountUid),
            monthlyBudget: Value(a.monthlyBudget?.cents),
            sortOrder: Value(last.read<int>('m') + 1),
            people: Value(_encodePeople(a.people)),
            myPersonId: Value(a.myPersonId),
          ),
        );
  }

  @override
  Future<void> reorder(List<String> ids) => _db.transaction(() async {
    for (var i = 0; i < ids.length; i++) {
      await (_db.update(_db.accounts)..where((r) => r.id.equals(ids[i]))).write(
        AccountsCompanion(sortOrder: Value(i)),
      );
    }
  });

  @override
  Future<void> update(Account a) =>
      (_db.update(_db.accounts)..where((r) => r.id.equals(a.id))).write(
        AccountsCompanion(
          name: Value(a.name),
          shortName: Value(a.shortName),
          number: Value(a.number),
          kind: Value(a.kind.name),
          colorIndex: Value(a.colorRef.paletteIndex),
          colorArgb: Value(a.colorRef.argb),
          openingBalance: Value(a.openingBalance.cents),
          monthlyBudget: Value(a.monthlyBudget?.cents),
          people: Value(_encodePeople(a.people)),
          myPersonId: Value(a.myPersonId),
        ),
      );

  @override
  Future<Account?> getById(String id) async {
    final row = await (_db.select(
      _db.accounts,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<T> inTransaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  String? _encodePeople(List<Person> people) => people.isEmpty
      ? null
      : jsonEncode([
          for (final p in people) {'id': p.id, 'name': p.name},
        ]);

  List<Person> _decodePeople(String? json) => [
    if (json != null)
      for (final p in jsonDecode(json) as List<Object?>)
        if (p case {'id': final String id, 'name': final String name})
          Person(id: id, name: name),
  ];

  Account _toDomain(AccountRow r) => Account(
    id: r.id,
    name: r.name,
    shortName: r.shortName,
    number: r.number,
    kind: AccountKind.values.byName(r.kind),
    colorRef: r.colorArgb != null
        ? ColorRef.custom(r.colorArgb!)
        : ColorRef.palette(r.colorIndex ?? 0),
    openingBalance: Money(r.openingBalance),
    bankAccountUid: r.bankAccountUid,
    monthlyBudget: r.monthlyBudget == null ? null : Money(r.monthlyBudget!),
    people: _decodePeople(r.people),
    myPersonId: r.myPersonId,
  );
}
