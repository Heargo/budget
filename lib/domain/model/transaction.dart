import '../money.dart';
import 'transaction_source.dart';

/// A signed movement on an account (expense negative, income positive).
class Transaction {
  const Transaction({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amount,
    this.categoryId,
    required this.label,
    required this.source,
    this.transferId,
    this.scheduledPaymentId,
    this.bankReference,
    this.personId,
  });

  final String id;
  final String accountId;
  final DateTime date;
  final Money amount;
  final String? categoryId;
  final String label;
  final TransactionSource source;
  final String? transferId;
  final String? scheduledPaymentId;
  final String? bankReference;

  /// Who made it, on a joint account; null when unknown.
  final String? personId;
}
