/// The points of the review of the ticket « Synchro du compte joint entre deux
/// téléphones » that show on screen.
library;

import 'package:budget/application/providers.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../helpers/joint_screen.dart';

const _reason = "L'autre compte de ce virement n'est pas sur ce téléphone";
const _confirmDelete = 'Supprimer ce paiement programmé ?';

ScheduledPayment _transfer(
  String id, {
  required String from,
  required String to,
  required int cents,
}) => ScheduledPayment(
  id: id,
  accountId: from,
  toAccountId: to,
  amount: Money(cents),
  label: 'Apport $id',
  kind: ScheduledPaymentKind.transfer,
  recurrence: Recurrence(
    start: DateTime(2026, 12, 5),
    interval: const Interval(1, IntervalUnit.month),
    end: const RecurrenceEnd.never(),
  ),
  materializedThrough: DateTime(2026, 11, 26),
);

/// The app holds, on the shared joint account, two scheduled transfers whose
/// other account is on Léa's phone : `sp-in` brings 200,00 €, `sp-out` takes
/// 50,00 €.
Future<JointApp> _app(WidgetTester tester, {bool stopped = false}) async {
  tallView(tester);
  final joint = await JointApp.create(tester);
  await joint.share(
    after: (app) async {
      final other = joint.other;
      final shared = await other.joint();
      await other.addAccount(id: 'b-perso', name: 'Perso Léa');
      await other.upsertPayment(
        _transfer('sp-in', from: 'b-perso', to: shared, cents: -20000),
      );
      await other.upsertPayment(
        _transfer('sp-out', from: shared, to: 'b-perso', cents: -5000),
      );
      await other.sync();
      if (stopped) await app.read(sharingProvider).stop();
    },
  );
  await joint.boot();
  await tapOn(tester, find.byTooltip('Comptes'));
  await tapOn(tester, find.text('Compte joint'));
  return joint;
}

Future<ScheduledPayment?> _stored(
  WidgetTester tester,
  JointApp joint,
  String id,
) async {
  final all = await drive(
    tester,
    DriftScheduledPaymentRepository(joint.db).getAll(),
  );
  return all.where((p) => p.id == id).firstOrNull;
}

Future<void> _open(WidgetTester tester, String id) async {
  await tapOn(tester, find.byKey(const Key('scheduled.all')));
  await tapOn(tester, find.byKey(Key('scheduledList.row.$id')));
}

Finder _row(String id) => find.byKey(Key('scheduled.$id'));

Future<void> _swipe(WidgetTester tester, String id) async {
  await tester.ensureVisible(_row(id));
  await settle(tester);
  await tester.drag(_row(id), const Offset(-600, 0));
  await settle(tester);
}

/// Opens the sheet of the account [id], selected by [name].
Future<JointApp> _sheet(
  WidgetTester tester,
  String id, {
  String? name,
  bool shared = false,
}) async {
  tallView(tester);
  final joint = await JointApp.create(tester);
  if (shared) await joint.share();
  await joint.boot();
  await tapOn(tester, find.byTooltip('Comptes'));
  if (name != null) await tapOn(tester, find.text(name));
  await tapOn(tester, find.byKey(Key('account.edit.$id')));
  return joint;
}

const _entry = Key('account.share');
const _showQr = 'Afficher mon QR code';

Future<Account> _account(
  WidgetTester tester,
  JointApp joint,
  String id,
) async => (await drive<Account?>(
  tester,
  DriftAccountRepository(joint.db).getById(id),
))!;

Set<String> _people(Account a) => {for (final p in a.people) p.name};

/// « Salle » scheduled on the shared account, then changed on one phone and
/// deleted on the other.
Future<JointApp> _paymentDisagreement(
  WidgetTester tester, {
  required bool deletedHere,
}) async {
  tallView(tester);
  final joint = await JointApp.create(tester);
  ScheduledPayment gym(String label) => ScheduledPayment(
    id: 'sp-gym',
    accountId: DemoData.jointAccountId,
    amount: const Money(-3000),
    label: label,
    kind: ScheduledPaymentKind.bill,
    recurrence: Recurrence(
      start: DateTime(2026, 12, 5),
      interval: const Interval(1, IntervalUnit.month),
      end: const RecurrenceEnd.never(),
    ),
    materializedThrough: DateTime(2026, 11, 26),
  );
  await joint.share(
    before: (_) =>
        DriftScheduledPaymentRepository(joint.db).upsert(gym('Salle')),
    after: (app) async {
      joint.net.disconnect();
      final here = app.read(scheduledPaymentRepositoryProvider);
      final there = joint.other;
      final theirs = (await there.payments()).firstWhere(
        (p) => p.id == 'sp-gym',
      );
      if (deletedHere) {
        await here.delete('sp-gym');
        await there.upsertPayment(theirs.copyWith(active: false));
      } else {
        await here.upsert(gym('Salle').copyWith(active: false));
        await there.container
            .read(scheduledPaymentRepositoryProvider)
            .delete('sp-gym');
      }
      joint.net.heal();
      await there.sync();
    },
  );
  await joint.boot();
  await joint.openJoint();
  return joint;
}

void main() {
  group('4. the sign of a lone scheduled transfer', () {
    for (final (moment, stopped) in [
      ('while the account is shared', false),
      ('after the share', true),
    ]) {
      for (final (id, cents) in [('sp-in', 20000), ('sp-out', -5000)]) {
        testWidgets('$moment, saving $id with another label keeps $cents', (
          tester,
        ) async {
          final joint = await _app(tester, stopped: stopped);
          expect((await _stored(tester, joint, id))!.amount.cents, cents);
          await _open(tester, id);

          await tester.enterText(
            find.byKey(const Key('add.label')),
            'Part de Léa',
          );
          await settle(tester);
          await tapOn(tester, find.byKey(const Key('add.save')));

          final saved = (await _stored(tester, joint, id))!;
          expect(saved.label, 'Part de Léa');
          expect(saved.amount.cents, cents);
        });
      }
    }

    testWidgets('after the share, a new amount stays money coming in', (
      tester,
    ) async {
      final joint = await _app(tester, stopped: true);
      await _open(tester, 'sp-in');

      await tester.enterText(find.byKey(const Key('add.amount')), '150');
      await settle(tester);
      await tapOn(tester, find.byKey(const Key('add.save')));

      expect((await _stored(tester, joint, 'sp-in'))!.amount.cents, 15000);
    });
  });

  group('6. deleting a locked scheduled transfer', () {
    testWidgets('a swipe does not delete it while shared, and says why', (
      tester,
    ) async {
      final joint = await _app(tester);

      await _swipe(tester, 'sp-in');

      expect(said(_confirmDelete), findsNothing);
      expect(said(_reason), findsOneWidget);
      expect(_row('sp-in'), findsOneWidget);
      expect(await _stored(tester, joint, 'sp-in'), isNotNull);
    });

    testWidgets('its own screen does not delete it either', (tester) async {
      final joint = await _app(tester);
      await _open(tester, 'sp-in');
      expect(find.byKey(const Key('add.sharedLock')), findsOneWidget);

      final delete = find.widgetWithText(TextButton, 'Supprimer');
      if (delete.evaluate().isNotEmpty) await tapOn(tester, delete);

      expect(said(_confirmDelete), findsNothing);
      expect(await _stored(tester, joint, 'sp-in'), isNotNull);
    });

    testWidgets('after the share, the swipe deletes it', (tester) async {
      final joint = await _app(tester, stopped: true);

      await _swipe(tester, 'sp-in');
      expect(said(_confirmDelete), findsOneWidget);
      await tapOn(tester, find.widgetWithText(TextButton, 'Supprimer'));

      expect(await _stored(tester, joint, 'sp-in'), isNull);
    });

    testWidgets('while shared, another scheduled payment of the joint account '
        'is still deleted by a swipe', (tester) async {
      final joint = await _app(tester);
      expect(
        (await _stored(tester, joint, 'sp-10'))!.accountId,
        DemoData.jointAccountId,
      );

      await _swipe(tester, 'sp-10');
      expect(said(_confirmDelete), findsOneWidget);
      await tapOn(tester, find.widgetWithText(TextButton, 'Supprimer'));

      expect(await _stored(tester, joint, 'sp-10'), isNull);
    });
  });

  group('12. « Partager » as soon as the switch is on', () {
    testWidgets('a current account turned joint offers to share, and opening '
        'it saves the sheet first', (tester) async {
      final joint = await _sheet(tester, DemoData.currentAccountId);
      expect(find.byKey(_entry), findsNothing);

      await tapOn(tester, find.byKey(const Key('account.joint')));
      expect(find.byKey(_entry), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('account.person.me')),
        'Hugo',
      );
      await tester.enterText(
        find.byKey(const Key('account.person.other')),
        'Léa',
      );
      await settle(tester);
      await tapOn(tester, find.byKey(_entry));

      final saved = await _account(tester, joint, DemoData.currentAccountId);
      expect(saved.kind, AccountKind.joint);
      expect(_people(saved), {'Hugo', 'Léa'});
      expect(said(_showQr), findsOneWidget);
    });

    testWidgets('a name just typed on a joint account is saved before the '
        'share opens', (tester) async {
      final joint = await _sheet(
        tester,
        DemoData.jointAccountId,
        name: 'Compte joint',
      );

      await tester.enterText(
        find.byKey(const Key('account.person.other')),
        'Léa Martin',
      );
      await settle(tester);
      await tapOn(tester, find.byKey(_entry));

      final saved = await _account(tester, joint, DemoData.jointAccountId);
      expect(_people(saved), {'Hugo', 'Léa Martin'});
      expect(said(_showQr), findsOneWidget);
    });

    testWidgets('an invalid sheet stays open with its error, nothing saved '
        'nor shared', (tester) async {
      final joint = await _sheet(
        tester,
        DemoData.jointAccountId,
        name: 'Compte joint',
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Compte joint'),
        '',
      );
      await settle(tester);
      await tapOn(tester, find.byKey(_entry));

      expect(said('Saisissez un nom'), findsOneWidget);
      expect(find.byKey(const Key('account.person.other')), findsOneWidget);
      expect(said(_showQr), findsNothing);
      final kept = await _account(tester, joint, DemoData.jointAccountId);
      expect(kept.name, 'Compte joint');
    });

    testWidgets('switching the mode off again removes the entry', (
      tester,
    ) async {
      await _sheet(tester, DemoData.currentAccountId);

      await tapOn(tester, find.byKey(const Key('account.joint')));
      await tapOn(tester, find.byKey(const Key('account.joint')));

      expect(find.byKey(_entry), findsNothing);
    });

    testWidgets('while another account is shared, none appears', (
      tester,
    ) async {
      await _sheet(
        tester,
        DemoData.currentAccountId,
        name: 'Compte courant',
        shared: true,
      );

      await tapOn(tester, find.byKey(const Key('account.joint')));

      expect(find.byKey(_entry), findsNothing);
    });
  });

  testWidgets('13. linking a bank line of another amount to a locked '
      'movement: the screen says why it cannot', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.share(
      before: (_) => insertOp(
        joint.db,
        'in',
        20000,
        'Virement reçu',
        transferId: 'tr-far',
      ),
    );
    await tester.runAsync(
      () => DriftBankSyncRepository(joint.db).importNew([
        BankTransaction(
          reference: 'e-in',
          accountId: DemoData.jointAccountId,
          bookingDate: DateTime(2026, 11, 27),
          amount: const Money(21000),
          rawLabel: 'VIR APPORT',
        ),
      ]),
    );
    await joint.boot();
    await tapOn(tester, find.byTooltip('Synchro'));
    await tapOn(tester, find.byKey(const Key('sync.associations')));
    await tapOn(tester, find.byKey(const Key('associations.row.e-in')));
    final pick = find.byKey(const Key('associations.drawer.pick.in'));
    if (pick.evaluate().isEmpty) {
      await tapOn(tester, find.byKey(const Key('associations.drawer.choose')));
    }
    await tapOn(tester, pick);
    final confirm = find.text('Lier et corriger');
    if (confirm.evaluate().isNotEmpty) await tapOn(tester, confirm);

    expect(said(_reason), findsOneWidget);
    expect((await joint.op('in'))!.amount.cents, 20000);
    expect((await joint.op('in'))!.bankReference, isNull);
  });

  group('15. a scheduled payment deleted on one side is told in the '
      'masculine', () {
    for (final (name, deletedHere, row, mine, theirs, gone) in [
      (
        'deleted on the other phone',
        false,
        "Supprimé sur l'autre téléphone, modifié ici",
        'Le garder',
        'Le supprimer',
        'theirs',
      ),
      (
        'deleted here',
        true,
        "Supprimé ici, modifié sur l'autre téléphone",
        'Le supprimer',
        'Le garder',
        'mine',
      ),
    ]) {
      testWidgets(name, (tester) async {
        await _paymentDisagreement(tester, deletedHere: deletedHere);

        expect(saidIn('joint.conflict.sp-gym', row), findsOneWidget);
        await tapOn(tester, find.byKey(const Key('joint.conflict.sp-gym')));

        expect(
          said(
            "Supprimé sur un téléphone et modifié sur l'autre avant la "
            'synchro.',
          ),
          findsOneWidget,
        );
        expect(saidIn('joint.choice.mine', mine), findsOneWidget);
        expect(saidIn('joint.choice.theirs', theirs), findsOneWidget);
        final kept = gone == 'mine' ? 'theirs' : 'mine';
        expect(saidIn('joint.choice.$gone', 'supprimé '), findsOneWidget);
        expect(saidIn('joint.choice.$kept', 'modifié '), findsOneWidget);
      });
    }
  });
}
