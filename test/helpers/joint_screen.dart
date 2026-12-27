import 'dart:async';

import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/sharing/phone_link.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_secret_store.dart';
import 'joint_fixtures.dart';
import 'pump_app.dart';
import 'two_phones.dart';

export 'two_phones.dart';

/// A scripted QR code reader.
class FakeQrScanner implements QrScanner {
  String? result;
  bool unavailable = false;
  int scans = 0;

  @override
  bool supported = true;

  @override
  Future<String?> scan() async {
    scans++;
    if (unavailable) throw const QrScannerUnavailable();
    return supported ? result : null;
  }
}

/// The link of the app, counting what the app asks of it.
class SpyPhoneLink implements PhoneLink {
  SpyPhoneLink(this.inner);

  final FakePhoneLink inner;
  int starts = 0;
  int stops = 0;

  /// Exchanges the app started itself.
  int exchanges = 0;

  @override
  Future<void> start() {
    starts++;
    return inner.start();
  }

  @override
  Future<void> stop() {
    stops++;
    return inner.stop();
  }

  @override
  String? get invitation => inner.invitation;

  @override
  Future<PairingAttempt> join(String invitation) => inner.join(invitation);

  @override
  Stream<PairingAttempt> get pairingRequests => inner.pairingRequests;

  @override
  PairedPhone? get paired => inner.paired;

  @override
  Future<void> forget() => inner.forget();

  @override
  Future<Map<String, Object?>> exchange(Map<String, Object?> request) {
    exchanges++;
    return inner.exchange(request);
  }

  @override
  set responder(
    Future<Map<String, Object?>> Function(Map<String, Object?>)? value,
  ) => inner.responder = value;
}

/// [s] without the typographic apostrophes and unbreakable spaces.
String _plain(String s) =>
    s.replaceAll('’', "'").replaceAll('\u00a0', ' ').replaceAll('\u202f', ' ');

/// A visible text containing [text].
Finder said(String text) => find.byWidgetPredicate(
  (w) => w is RichText && _plain(w.text.toPlainText()).contains(_plain(text)),
  description: 'a text containing "$text"',
);

/// [said], within the widget of key [key].
Finder saidIn(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: said(text));

/// Lets the database, the fake network and the animations run. Never waits
/// for an endless progress indicator.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 200; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
    await tester.pump(const Duration(milliseconds: 6));
  }
}

/// Completes [future] while the app keeps running.
Future<T> drive<T>(WidgetTester tester, Future<T> future) async {
  var done = false;
  late T value;
  Object? error;
  StackTrace? trace;
  unawaited(
    future.then(
      (v) {
        value = v;
        done = true;
      },
      onError: (Object e, StackTrace s) {
        error = e;
        trace = s;
        done = true;
      },
    ),
  );
  for (var i = 0; i < 400 && !done; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
    await tester.pump(const Duration(milliseconds: 5));
  }
  if (!done) fail('the future never completed');
  if (error != null) Error.throwWithStackTrace(error!, trace!);
  return value;
}

/// Taps [finder], scrolling to it first.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

void tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The app and a second simulated phone on a fake network.
///
/// By default the app is Hugo's phone (it shows the QR code) with the demo
/// joint account, and [other] is Léa's. With `scans: true` the app is the one
/// that scans and [other] shows the QR code of its account `a-joint`.
class JointApp {
  JointApp._(this.tester, this.db, this.net, this.link, this.other);

  final WidgetTester tester;
  final AppDatabase db;
  final FakeNetwork net;
  final SpyPhoneLink link;
  final Phone other;
  final secrets = FakeSecretStore();
  final scanner = FakeQrScanner();

  static Future<JointApp> create(
    WidgetTester tester, {
    bool scans = false,
  }) async {
    final db = (await tester.runAsync(demoDatabase))!;
    final net = FakeNetwork();
    final other = Phone(scans ? net.a : net.b);
    if (!scans) await tester.runAsync(() => setJointPeople(db));
    return JointApp._(
      tester,
      db,
      net,
      SpyPhoneLink(scans ? net.b : net.a),
      other,
    );
  }

  /// Associates both phones before the app starts, [other] creating a new
  /// account. [before] writes on the app's database ahead of the association,
  /// [after] changes things on both sides once they share.
  Future<void> share({
    Future<void> Function(ProviderContainer app)? before,
    Future<void> Function(ProviderContainer app)? after,
  }) async {
    await tester.runAsync(() async {
      final app = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          secretStoreProvider.overrideWithValue(secrets),
          phoneLinkProvider.overrideWithValue(net.a),
        ],
      );
      await before?.call(app);
      final mine = app.read(sharingProvider);
      await mine.offer(DemoData.jointAccountId);
      final incoming = mine.pairingRequests.first;
      final theirs = await other.sharing.join(net.a.invitation!);
      final request = await incoming;
      await Future.wait([mine.confirm(request), other.sharing.confirm(theirs)]);
      await other.sharing.unite();
      await after?.call(app);
      app.dispose();
      await net.a.stop();
      net.a.responder = null;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
  }

  /// Starts the app.
  Future<void> boot({Locale locale = const Locale('fr')}) async {
    await pumpApp(
      tester,
      database: db,
      locale: locale,
      overrides: [
        secretStoreProvider.overrideWithValue(secrets),
        phoneLinkProvider.overrideWithValue(link),
        qrScannerProvider.overrideWithValue(scanner),
      ],
    );
    await settle(tester);
  }

  ProviderContainer get app =>
      ProviderScope.containerOf(tester.element(find.byType(BudgetApp)));

  Future<SharingState> state() =>
      drive(tester, app.read(sharingProvider).watchState().first);

  Future<Transaction?> op(String id) =>
      drive(tester, app.read(transactionRepositoryProvider).getById(id));

  /// Enters an operation on the joint account in the app.
  Future<void> spend(int cents, String label) => drive(
    tester,
    addTransaction(
      repository: app.read(transactionRepositoryProvider),
      clock: app.read(clockProvider),
      accountId: DemoData.jointAccountId,
      amount: Money(cents),
      label: label,
    ),
  );

  /// Opens the shared account screen from the Sync tab.
  Future<void> openJoint({String tab = 'Synchro'}) async {
    await tapOn(tester, find.byTooltip(tab));
    await tapOn(tester, find.byKey(const Key('sync.joint')));
  }
}

/// Stores an operation of the app, without any guard.
Future<void> insertOp(
  AppDatabase db,
  String id,
  int cents,
  String label, {
  String account = DemoData.jointAccountId,
  String? transferId,
  int day = 27,
}) => DriftTransactionRepository(db).add(
  Transaction(
    id: id,
    accountId: account,
    date: DateTime(2026, 11, day),
    amount: Money(cents),
    categoryId: null,
    label: label,
    source: TransactionSource.manual,
    transferId: transferId,
  ),
);

/// Changes the amount of [id] through the use case, at the time of the clock
/// of [container].
Future<void> changeAmount(
  ProviderContainer container,
  String id,
  int cents,
) async {
  final repository = container.read(transactionRepositoryProvider);
  final t = (await repository.getById(id))!;
  await updateTransaction(
    repository: repository,
    transaction: Transaction(
      id: t.id,
      accountId: t.accountId,
      date: t.date,
      amount: Money(cents),
      categoryId: t.categoryId,
      label: t.label,
      source: t.source,
      transferId: t.transferId,
      scheduledPaymentId: t.scheduledPaymentId,
      bankReference: t.bankReference,
      personId: t.personId,
    ),
  );
}

/// « Courses drive » changed on both phones: 61,30 € here at 10:00, 63,10 € on
/// Léa's at 12:52.
Future<void> amountDisagreement(JointApp joint) => joint.share(
  before: (_) => insertOp(joint.db, 'op-drive', -6000, 'Courses drive'),
  after: (app) async {
    joint.net.disconnect();
    await changeAmount(app, 'op-drive', -6130);
    joint.other.clock.value = DateTime(2026, 11, 27, 12, 52);
    await changeAmount(joint.other.container, 'op-drive', -6310);
    joint.net.heal();
    await joint.other.sync();
  },
);

/// « Cinéma » changed here, deleted on Léa's phone.
Future<void> deletionDisagreement(JointApp joint) => joint.share(
  before: (_) => insertOp(joint.db, 'op-cine', -2100, 'Cinéma'),
  after: (app) async {
    joint.net.disconnect();
    await changeAmount(app, 'op-cine', -2400);
    await joint.other.remove('op-cine');
    joint.net.heal();
    await joint.other.sync();
  },
);
