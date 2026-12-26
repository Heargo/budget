import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/model/scheduled_payment.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import 'joint_people.dart';
import 'providers.dart';

const _uuid = Uuid();

/// Materializes what is due, once, when the app starts (the daily run is B05).
///
/// Errors stay in the provider's state; anything that needs up-to-date
/// occurrences (the forecast) awaits it and so sees them.
final launchMaterializationProvider = FutureProvider<void>((ref) {
  final now = ref.read(clockProvider).now();
  return materializeDueOccurrences(ref, DateTime(now.year, now.month, now.day));
});

/// Turns every occurrence that came due up to [today] (a day, no time) into
/// transactions, once: each payment is covered in
/// `(materializedThrough ?? today − 1 day, today]`, then marked materialized
/// through [today], even when nothing was created. A payment's transactions
/// and its `materializedThrough` are written together, all or nothing.
Future<void> materializeDueOccurrences(Ref ref, DateTime today) async {
  final payments = ref.read(scheduledPaymentRepositoryProvider);
  final all = await payments.getAll();
  for (final p in all) {
    if (!p.active) continue;
    // A transfer without a destination cannot be made into transactions
    // (the app never creates one): leave it untouched rather than fail the
    // whole run.
    if (p.kind == ScheduledPaymentKind.transfer && p.toAccountId == null) {
      continue;
    }
    final done = p.materializedThrough;
    if (done != null && !done.isBefore(today)) continue;
    final from = done == null
        ? today
        : DateTime(done.year, done.month, done.day + 1);
    final to = DateTime(today.year, today.month, today.day + 1);
    final created = [
      for (final date in p.dueBetween(from: from, to: to))
        ..._transactionsFor(p, date),
    ];
    final shift = p.shift;
    // The shifted occurrence is made: the shift goes, and its original date
    // must not be made again.
    final used =
        shift != null && !shift.to.isBefore(from) && shift.to.isBefore(to);
    final through = used && shift.from.isAfter(today) ? shift.from : today;
    await payments.materialize(
      used ? p.copyWith(clearShift: true) : p,
      created,
      through,
    );
  }
}

List<Transaction> _transactionsFor(ScheduledPayment p, DateTime date) {
  Transaction make(String account, Money amount, {String? transferId}) =>
      Transaction(
        id: _uuid.v4(),
        accountId: account,
        date: date,
        amount: amount,
        categoryId: transferId == null ? p.categoryId : null,
        label: p.label,
        source: TransactionSource.manual,
        transferId: transferId,
        scheduledPaymentId: p.id,
        personId: p.personId,
      );
  final to = p.toAccountId;
  if (p.kind == ScheduledPaymentKind.transfer && to != null) {
    final transferId = _uuid.v4();
    return [
      make(p.accountId, -p.amount.abs(), transferId: transferId),
      make(to, p.amount.abs(), transferId: transferId),
    ];
  }
  return [make(p.accountId, p.amount)];
}

/// Pauses or resumes a payment. Resuming moves `materializedThrough` to the
/// eve of today, so the pause is not caught up.
Future<void> setScheduledPaymentActive(Ref ref, String id, bool active) async {
  final repository = ref.read(scheduledPaymentRepositoryProvider);
  final payment = (await repository.getAll()).firstWhere((p) => p.id == id);
  if (payment.active == active) return;
  if (!active) {
    await repository.upsert(payment.copyWith(active: false));
    return;
  }
  final now = ref.read(clockProvider).now();
  final today = DateTime(now.year, now.month, now.day);
  final shift = payment.shift;
  final past = shift != null && shift.to.isBefore(today);
  await repository.upsert(
    payment.copyWith(
      active: true,
      materializedThrough: DateTime(now.year, now.month, now.day - 1),
      clearShift: past,
    ),
  );
}

/// Replaces the payment; transactions already created are left as they are.
Future<void> updateScheduledPayment(Ref ref, ScheduledPayment payment) =>
    writeNamingPerson(ref.read(accountRepositoryProvider), payment.personId, [
      payment.accountId,
      payment.toAccountId,
    ], () => ref.read(scheduledPaymentRepositoryProvider).upsert(payment));
