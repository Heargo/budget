import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/model/account.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import 'joint_people.dart';
import 'providers.dart';
import 'sharing.dart';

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
    if (isLoneTransfer(p) && !await _makesAlone(ref, p)) continue;
    final done = p.materializedThrough;
    if (done != null && !done.isBefore(today)) continue;
    final from = done == null
        ? today
        : DateTime(done.year, done.month, done.day + 1);
    final to = DateTime(today.year, today.month, today.day + 1);
    final shift = p.shift;
    final entries = ref.read(transactionRepositoryProvider);
    final created = <Transaction>[];
    var shifted = false;
    for (final date in p.dueBetween(from: from, to: to)) {
      // The moved occurrence is identified by its original date.
      final moved = !shifted && shift != null && date == shift.to;
      shifted = shifted || moved;
      for (final t in _transactionsFor(p, date, moved ? shift.from : date)) {
        // Already there when the other phone made it.
        if (await entries.getById(t.id) == null) created.add(t);
      }
    }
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

/// Whether this phone makes the movement of a transfer received from the other
/// one, without its other account. Only an account that is or was joint holds
/// such a transfer (its persons stay), and while it is shared the other phone
/// makes both movements. Elsewhere a transfer without destination is broken:
/// it is left untouched rather than failing the whole run.
Future<bool> _makesAlone(Ref ref, ScheduledPayment p) async {
  final account = await ref
      .read(accountRepositoryProvider)
      .getById(p.accountId);
  if (account == null ||
      (account.kind != AccountKind.joint && account.people.isEmpty)) {
    return false;
  }
  return await ref.read(sharingProvider).sharedAccountId() != p.accountId;
}

/// The transactions of the occurrence of [p] made on [date] and due on [due].
/// Their identifiers depend on the payment and [due] only, so that two phones
/// sharing the payment make the same ones.
List<Transaction> _transactionsFor(
  ScheduledPayment p,
  DateTime date,
  DateTime due,
) {
  String idOf(String part) => _uuid.v5(
    Namespace.url.value,
    'budget:occurrence:${p.id}:${due.year}-${due.month}-${due.day}:$part',
  );
  Transaction make(
    String account,
    Money amount, {
    String part = 'single',
    String? transferId,
    String? categoryId,
  }) => Transaction(
    id: idOf(part),
    accountId: account,
    date: date,
    amount: amount,
    categoryId: categoryId,
    label: p.label,
    source: TransactionSource.manual,
    transferId: transferId,
    scheduledPaymentId: p.id,
    personId: p.personId,
  );
  final to = p.toAccountId;
  if (p.kind == ScheduledPaymentKind.transfer && to != null) {
    final transferId = idOf('transfer');
    return [
      make(p.accountId, -p.amount.abs(), part: 'from', transferId: transferId),
      make(to, p.amount.abs(), part: 'to', transferId: transferId),
    ];
  }
  if (p.kind == ScheduledPaymentKind.transfer) {
    // The other account is on the other phone: this movement only, under the
    // identifiers that phone gives it.
    return [
      make(
        p.accountId,
        p.amount,
        part: p.amount.cents < 0 ? 'from' : 'to',
        transferId: idOf('transfer'),
        categoryId: p.categoryId,
      ),
    ];
  }
  return [make(p.accountId, p.amount, categoryId: p.categoryId)];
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
/// [overrideShared] as in `updateTransaction`.
Future<void> updateScheduledPayment(
  Ref ref,
  ScheduledPayment payment, {
  bool overrideShared = false,
}) async {
  final repository = ref.read(scheduledPaymentRepositoryProvider);
  for (final p in await repository.getAll()) {
    if (!overrideShared &&
        p.id == payment.id &&
        p.kind == ScheduledPaymentKind.transfer &&
        p.toAccountId == null &&
        (p.amount != payment.amount ||
            p.recurrence.start != payment.recurrence.start ||
            p.recurrence.interval != payment.recurrence.interval ||
            p.recurrence.end != payment.recurrence.end)) {
      throw LockedTransfer(p.id);
    }
  }
  await writeNamingPerson(
    ref.read(accountRepositoryProvider),
    payment.personId,
    [payment.accountId, payment.toAccountId],
    () => repository.upsert(payment),
  );
}
