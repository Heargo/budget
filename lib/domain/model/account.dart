import '../money.dart';
import 'color_ref.dart';

enum AccountKind { current, joint, savings }

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.shortName,
    required this.number,
    required this.kind,
    required this.colorRef,
    required this.openingBalance,
    this.bankAccountUid,
    this.monthlyBudget,
  });

  final String id;
  final String name;
  final String shortName;

  /// Last four digits.
  final String number;
  final AccountKind kind;
  final ColorRef colorRef;
  final Money openingBalance;
  final String? bankAccountUid;

  /// Monthly budget of the account; null when none is set.
  final Money? monthlyBudget;
}
