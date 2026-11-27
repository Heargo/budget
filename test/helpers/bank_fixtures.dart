import 'dart:convert';
import 'dart:io';

import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';

/// Bank transactions recorded in `test/fixtures/bank/<name>.json`.
List<BankTransaction> loadBankFixture(String name) {
  final json = jsonDecode(
    File('test/fixtures/bank/$name.json').readAsStringSync(),
  ) as List<dynamic>;
  return [
    for (final e in json.cast<Map<String, dynamic>>())
      BankTransaction(
        reference: e['reference'] as String,
        accountId: e['accountId'] as String,
        bookingDate: DateTime.parse(e['bookingDate'] as String),
        amount: Money(e['amount'] as int),
        rawLabel: e['rawLabel'] as String,
      ),
  ];
}
