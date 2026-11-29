import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const _total = '11\u202f532,72\u00a0€';
const _joint = '964,10\u00a0€';

final _tile = find.byKey(const Key('home.balance'));
final _masked = find.descendant(
  of: _tile,
  matching: find.textContaining('••••'),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpHome(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
  AppDatabase? database,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester, locale: locale, database: database);
  await _settle(tester);
}

Future<void> _toggle(WidgetTester tester) async {
  await tester.tap(_tile);
  await _settle(tester);
}

void main() {
  testWidgets('hidden by default: label, masked value, no balance amount', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(_tile, findsOneWidget);
    expect(
      find.descendant(of: _tile, matching: find.text('Solde des comptes')),
      findsOneWidget,
    );
    expect(_masked, findsOneWidget);
    expect(find.text(_total), findsNothing);
    expect(
      find.descendant(
        of: _tile,
        matching: find.byIcon(Icons.visibility_off_outlined),
      ),
      findsOneWidget,
    );
    expect(find.text('Reste à dépenser'), findsNothing);
    expect(find.text('Soit par jour'), findsNothing);
    expect(find.text('Moyenne par mois'), findsNothing);
  });

  testWidgets('tap shows the sum of all accounts, tap again hides it', (
    tester,
  ) async {
    await _pumpHome(tester);

    await _toggle(tester);
    expect(
      find.descendant(of: _tile, matching: find.text(_total)),
      findsOneWidget,
    );
    expect(_masked, findsNothing);
    expect(
      find.descendant(
        of: _tile,
        matching: find.byIcon(Icons.visibility_outlined),
      ),
      findsOneWidget,
    );

    await _toggle(tester);
    expect(find.text(_total), findsNothing);
    expect(_masked, findsOneWidget);
  });

  testWidgets('Joint filter: "Solde · Compte joint" and its balance', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _toggle(tester);

    await tester.tap(find.text('Joint'));
    await _settle(tester);

    expect(
      find.descendant(of: _tile, matching: find.text('Solde · Compte joint')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _tile, matching: find.text(_joint)),
      findsOneWidget,
    );
    expect(find.text(_total), findsNothing);
  });

  testWidgets('English: the tile reads "Account balance"', (tester) async {
    await _pumpHome(tester, locale: const Locale('en'));

    expect(
      find.descendant(of: _tile, matching: find.text('Account balance')),
      findsOneWidget,
    );
  });

  testWidgets('changing the period keeps the tile and its shown state', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() => seedDemoWithHistory(db));
    await _pumpHome(tester, database: db);
    await _toggle(tester);

    for (final (unit, start) in [
      ('week', '2026-11-23'),
      ('year', '2026-01-01'),
      ('month', '2026-10-01'),
    ]) {
      await tester.tap(find.byKey(const Key('home.month')));
      await _settle(tester);
      await tester.tap(find.byKey(Key('period.unit.$unit')));
      await _settle(tester);
      await tester.tap(find.byKey(Key('period.item.$start')));
      await _settle(tester);

      expect(_tile, findsOneWidget, reason: unit);
      expect(_masked, findsNothing, reason: unit);
      expect(
        find.descendant(
          of: _tile,
          matching: find.byIcon(Icons.visibility_outlined),
        ),
        findsOneWidget,
        reason: unit,
      );
    }
  });

  testWidgets('going to the background hides the balance again', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _toggle(tester);
    expect(find.text(_total), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(find.text(_total), findsNothing);
    expect(_masked, findsOneWidget);
  });

  testWidgets('the tile is a 48 dp semantic button, no amount exposed', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpHome(tester);

    expect(tester.getSize(_tile).height, greaterThanOrEqualTo(48));
    var node = tester.getSemantics(_tile);
    expect(node.label, contains('Afficher le solde'));
    expect(node.label, isNot(contains('••••')));
    expect(node.label, isNot(contains('€')));
    expect(node.flagsCollection.isButton, isTrue);
    expect(find.bySemanticsLabel(RegExp('11.532')), findsNothing);

    await _toggle(tester);
    node = tester.getSemantics(_tile);
    expect(node.label, contains('Masquer le solde'));
    expect(node.flagsCollection.isButton, isTrue);
    handle.dispose();
  });
}
