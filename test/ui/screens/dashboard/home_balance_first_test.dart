import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const _balanceAll = '11 532,72 €';
const _balanceCurrent = '2 148,62 €';
const _spentAll = '2 042,57 €';
const _spentCurrent = '1 732,27 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester);
  await _settle(tester);
}

Finder _in(String key, Finder matching) => find.descendant(
  of: find.byKey(Key(key)),
  matching: matching,
  matchRoot: true,
);

Finder _carousel() => find.byKey(const Key('home.carousel'));

Future<void> _swipeToCategories(WidgetTester tester) async {
  await tester.drag(_carousel(), const Offset(-600, 0));
  await _settle(tester);
}

/// True when [a] is displayed before [b] in reading order.
bool _before(WidgetTester tester, Finder a, Finder b) {
  final pa = tester.getTopLeft(a);
  final pb = tester.getTopLeft(b);
  if ((pa.dy - pb.dy).abs() <= 1) return pa.dx < pb.dx;
  return pa.dy < pb.dy;
}

void main() {
  testWidgets('all accounts: the balance of every account, in big', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Reste sur les comptes'), findsOneWidget);
    expect(_in('home.remaining', find.text(_balanceAll)), findsOneWidget);
  });

  testWidgets('all accounts: spent, budget and the budget ring below', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Dépensé en novembre'), findsOneWidget);
    expect(_in('home.spent', find.text(_spentAll)), findsOneWidget);
    expect(find.text('sur 2\u202f450\u00a0€ de budget'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.data != null &&
            RegExp(r'^83\s?%$').hasMatch(w.data!),
      ),
      findsOneWidget,
    );
    // The balance comes first, the spending line under it.
    expect(
      _before(
        tester,
        find.byKey(const Key('home.remaining')),
        find.byKey(const Key('home.spent')),
      ),
      isTrue,
    );
  });

  testWidgets('Courant filter: "Reste sur le Compte courant" and its spent', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.tap(find.text('Courant'));
    await _settle(tester);

    expect(find.text('Reste sur le Compte courant'), findsOneWidget);
    expect(find.text('Reste sur les comptes'), findsNothing);
    expect(_in('home.remaining', find.text(_balanceCurrent)), findsOneWidget);
    expect(_in('home.spent', find.text(_spentCurrent)), findsOneWidget);
  });

  testWidgets('no month forecast and no masked balance any more', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Prévision fin de mois'), findsNothing);
    expect(find.text('Dans le budget'), findsNothing);
    expect(find.text('Solde des comptes'), findsNothing);
    expect(find.byKey(const Key('home.balance')), findsNothing);
    expect(find.textContaining('••••'), findsNothing);
    expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);
  });

  testWidgets('the carousel has three tappable dots, the first one active', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(_carousel(), findsOneWidget);
    for (final i in [0, 1, 2]) {
      expect(find.byKey(Key('home.carousel.dot.$i')), findsOneWidget);
    }
    // The active dot is the wide one (18 against 6 in the mockup).
    expect(
      tester.getSize(find.byKey(const Key('home.carousel.dot.0'))).width,
      greaterThan(
        tester.getSize(find.byKey(const Key('home.carousel.dot.1'))).width,
      ),
    );
  });

  testWidgets('swipe left: Par catégorie with its four categories, 2nd dot '
      'active', (tester) async {
    await _pumpHome(tester);
    await _swipeToCategories(tester);

    expect(find.text('Par catégorie'), findsOneWidget);
    expect(find.text('Tout voir'), findsOneWidget);
    final names = [
      for (final n in ['Logement', 'Courses', 'Restaurants', 'Transport'])
        find.text(n),
    ];
    for (final f in names) {
      expect(f, findsOneWidget);
    }
    for (var i = 0; i < 3; i++) {
      expect(_before(tester, names[i], names[i + 1]), isTrue);
    }
    expect(
      tester.getSize(find.byKey(const Key('home.carousel.dot.1'))).width,
      greaterThan(
        tester.getSize(find.byKey(const Key('home.carousel.dot.0'))).width,
      ),
    );
  });

  testWidgets('tapping the first dot goes back to the main card', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _swipeToCategories(tester);

    await tester.tap(find.byKey(const Key('home.carousel.dot.0')));
    await _settle(tester);

    expect(find.text('Reste sur les comptes'), findsOneWidget);
    expect(find.text('Tout voir'), findsNothing);
    expect(
      tester.getSize(find.byKey(const Key('home.carousel.dot.0'))).width,
      greaterThan(
        tester.getSize(find.byKey(const Key('home.carousel.dot.1'))).width,
      ),
    );
  });

  testWidgets('tapping the second dot shows Par catégorie', (tester) async {
    await _pumpHome(tester);

    await tester.tap(find.byKey(const Key('home.carousel.dot.1')));
    await _settle(tester);

    expect(find.text('Par catégorie'), findsOneWidget);
    expect(find.text('Logement'), findsOneWidget);
  });

  testWidgets('À venir ce mois is the last section, after the latest '
      'operations', (tester) async {
    await _pumpHome(tester);

    final latest = find.text('Dernières opérations');
    final upcoming = find.text('À venir ce mois');
    expect(latest, findsOneWidget);
    expect(upcoming, findsOneWidget);
    expect(_before(tester, latest, upcoming), isTrue);
    expect(find.text('Assurance auto'), findsOneWidget);
    expect(find.text('−54,20\u00a0€'), findsOneWidget);
    // Below the newest operation and below every other operation shown.
    for (final label in ['Boulangerie', 'Carrefour City']) {
      expect(
        _before(tester, find.text(label), find.text('Assurance auto')),
        isTrue,
        reason: label,
      );
    }
  });
}
