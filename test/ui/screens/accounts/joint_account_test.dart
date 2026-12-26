import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_fixtures.dart';
import '../../../helpers/pump_app.dart';

const _switch = Key('account.joint');
const _me = Key('account.person.me');
const _other = Key('account.person.other');

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<AppDatabase> _openAccounts(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpApp(tester);
  await tester.tap(find.byTooltip('Comptes'));
  await _settle(tester);
  return db;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _edit(WidgetTester tester, String id) =>
    _tap(tester, find.byKey(Key('account.edit.$id')));

Future<void> _save(WidgetTester tester) async {
  await _tap(tester, find.text('Enregistrer'));
  await _settle(tester);
}

/// The savings choice of the sheet, a segment or a switch.
final _savings = find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byWidgetPredicate(
    (w) => w is Text && (w.data == 'Épargne' || w.data == "Compte d'épargne"),
  ),
);

/// The « Joint » label on the card of the account [id].
Finder _jointLabel(String id) => find.descendant(
  of: find
      .ancestor(
        of: find.byKey(Key('account.edit.$id')),
        matching: find.byType(Row),
      )
      .first,
  matching: find.text('Joint'),
);

Future<Account> _account(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async =>
    (await tester.runAsync(() => DriftAccountRepository(db).getById(id)))!;

void main() {
  testWidgets('turning Compte joint on for Compte courant shows the two '
      'names, then the Joint label on its card', (tester) async {
    final db = await _openAccounts(tester);
    expect(_jointLabel(DemoData.currentAccountId), findsNothing);
    await _edit(tester, DemoData.currentAccountId);
    expect(find.byKey(_me), findsNothing);
    expect(find.byKey(_other), findsNothing);

    await _tap(tester, find.byKey(_switch));
    expect(find.byKey(_me), findsOneWidget);
    expect(find.byKey(_other), findsOneWidget);
    await tester.enterText(find.byKey(_me), 'Hugo');
    await tester.enterText(find.byKey(_other), 'Léa');
    await _save(tester);

    expect(_jointLabel(DemoData.currentAccountId), findsOneWidget);
    final a = await _account(tester, db, DemoData.currentAccountId);
    expect(a.kind, AccountKind.joint);
    expect(a.people.firstWhere((p) => p.id == a.myPersonId).name, 'Hugo');
    expect(a.people.firstWhere((p) => p.id != a.myPersonId).name, 'Léa');

    await _edit(tester, DemoData.currentAccountId);
    expect(find.widgetWithText(TextField, 'Hugo'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Léa'), findsOneWidget);
  });

  testWidgets('choosing savings turns Compte joint off, and turning Compte '
      'joint on leaves savings', (tester) async {
    final db = await _openAccounts(tester);
    await _edit(tester, DemoData.jointAccountId);
    expect(find.byKey(_me), findsOneWidget);

    await _tap(tester, _savings);
    expect(find.byKey(_me), findsNothing);
    await _save(tester);
    expect(
      (await _account(tester, db, DemoData.jointAccountId)).kind,
      AccountKind.savings,
    );
    expect(_jointLabel(DemoData.jointAccountId), findsNothing);

    await _edit(tester, DemoData.jointAccountId);
    await _tap(tester, find.byKey(_switch));
    await _save(tester);

    expect(
      (await _account(tester, db, DemoData.jointAccountId)).kind,
      AccountKind.joint,
    );
    expect(_jointLabel(DemoData.jointAccountId), findsOneWidget);
    expect(
      find.byKey(const Key('accounts.card.acc-joint.savings')),
      findsNothing,
    );
  });

  testWidgets('the sheet of a joint account does not offer to share it yet, '
      'and turning the mode off makes it a current account', (tester) async {
    final db = await _openAccounts(tester);
    await _edit(tester, DemoData.jointAccountId);
    expect(find.byKey(_switch), findsOneWidget);
    expect(find.textContaining('Partager'), findsNothing);

    await _tap(tester, find.byKey(_switch));
    expect(find.byKey(_me), findsNothing);
    await _save(tester);

    expect(
      (await _account(tester, db, DemoData.jointAccountId)).kind,
      AccountKind.current,
    );
    expect(_jointLabel(DemoData.jointAccountId), findsNothing);
    expect(anyDoneBy, findsNothing);
  });
}
