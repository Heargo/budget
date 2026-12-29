import 'dart:convert';

import 'package:pointycastle/export.dart';

import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';

/// Parses a decimal string (`12.34`, `2.5`) to cents without going through
/// a double.
Money parseBankAmount(String amount) {
  final negative = amount.startsWith('-');
  final parts = amount.replaceFirst(RegExp('^[-+]'), '').split('.');
  final whole = int.parse(parts[0].isEmpty ? '0' : parts[0]);
  final frac = parts.length > 1
      ? parts[1].padRight(2, '0').substring(0, 2)
      : '00';
  final cents = whole * 100 + int.parse(frac);
  return Money(negative ? -cents : cents);
}

DateTime _date(String iso) {
  final p = iso.substring(0, 10).split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Maps an Enable Banking transaction to a [BankTransaction] of [accountId].
BankTransaction? mapBankTransaction(
  Map<String, dynamic> json, {
  required String accountId,
}) {
  final debit = json['credit_debit_indicator'] == 'DBIT';
  final raw = parseBankAmount(
    (json['transaction_amount'] as Map<String, dynamic>)['amount'] as String,
  );
  final remittance = (json['remittance_information'] as List<dynamic>?)
      ?.whereType<String>()
      .join(' ');
  final party =
      (json[debit ? 'creditor' : 'debtor'] as Map<String, dynamic>?)?['name'];
  final date =
      _str(json['transaction_date']) ??
      _str(json['value_date']) ??
      _str(json['booking_date']);
  final reference =
      _str(json['entry_reference']) ?? _str(json['transaction_id']);
  if (date == null) return null;
  final amount = debit ? -raw.abs() : raw.abs();
  final rawLabel = _str(remittance) ?? _str(party) ?? '';
  return BankTransaction(
    reference:
        reference ??
        _fallbackReference(accountId, date.substring(0, 10), amount, rawLabel),
    accountId: accountId,
    bookingDate: _date(date),
    amount: amount,
    rawLabel: rawLabel,
    isEntryReference: _str(json['entry_reference']) != null,
  );
}

/// Stable reference for a transaction the bank gave none: a SHA-256 of its
/// account, date, amount and label, prefixed so it never meets a real one.
String _fallbackReference(
  String accountId,
  String date,
  Money amount,
  String label,
) {
  final input = utf8.encode(
    [accountId, date, amount.cents, label].map(jsonEncode).join('|'),
  );
  final digest = SHA256Digest().process(input);
  final hex = digest.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return 'budget-fallback:$hex';
}

const _balancePreference = ['CLBD', 'ITBD', 'CLAV', 'ITAV', 'XPCD'];

/// The balance to compare with the app's: the first type present in the
/// order CLBD, ITBD, CLAV, ITAV, XPCD; null when none is there.
Money? preferredBankBalance(Iterable<({String type, Money amount})> balances) {
  for (final type in _balancePreference) {
    for (final b in balances) {
      if (b.type == type) return b.amount;
    }
  }
  return null;
}
