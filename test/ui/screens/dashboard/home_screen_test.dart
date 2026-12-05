import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const spentAll = '2 042,57 €';
const spentCurrent = '1 732,27 €';
const spentJoint = '310,30 €';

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

Future<void> _tapPill(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await _settle(tester);
}

Finder _textMatching(RegExp re) => find.byWidgetPredicate(
  (w) => w is Text && w.data != null && re.hasMatch(w.data!),
);

/// True when [a] is displayed before [b] in reading order.
bool _before(WidgetTester tester, Finder a, Finder b) {
  final pa = tester.getTopLeft(a);
  final pb = tester.getTopLeft(b);
  if ((pa.dy - pb.dy).abs() <= 1) return pa.dx < pb.dx;
  return pa.dy < pb.dy;
}

void main() {
  testWidgets('all accounts: the white card shows the month at a glance', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.text('Dépensé en novembre'), findsOneWidget);
    expect(find.text(spentAll), findsOneWidget);
    expect(find.text('sur 2 450 € de budget'), findsOneWidget);
    expect(_textMatching(RegExp(r'^83\s?%$')), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsNothing);
    expect(find.text('Reste à dépenser'), findsNothing);
    expect(find.text('Soit par jour'), findsNothing);
    expect(find.text('Moyenne par mois'), findsNothing);
    expect(find.byKey(const Key('home.remaining')), findsOneWidget);
  });

  testWidgets('the filter pills list the accounts by short name', (
    tester,
  ) async {
    await _pumpHome(tester);

    for (final name in ['Tous les comptes', 'Courant', 'Joint', 'Livret']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
  });

  testWidgets('Courant filter: spent 1 732,27 € and only its operations', (
    tester,
  ) async {
    await _pumpHome(tester);
    // The joint account's pharmacy is among the latest operations.
    expect(find.text('Pharmacie du Marché'), findsOneWidget);

    await _tapPill(tester, 'Courant');

    expect(find.text(spentCurrent), findsOneWidget);
    expect(find.text(spentAll), findsNothing);
    expect(find.text('Pharmacie du Marché'), findsNothing);
    expect(find.text('Loisirs'), findsNothing);
  });

  testWidgets('Joint filter then Tous: the total changes then comes back', (
    tester,
  ) async {
    await _pumpHome(tester);

    await _tapPill(tester, 'Joint');
    // Spent and forecast are equal for Joint (no history, nothing scheduled).
    expect(find.text(spentJoint), findsWidgets);
    expect(find.text('Boulangerie'), findsNothing);

    await _tapPill(tester, 'Tous les comptes');
    expect(find.text(spentAll), findsOneWidget);
    expect(find.text('Boulangerie'), findsOneWidget);
  });

  testWidgets('Par catégorie: Logement, Courses, Restaurants, Transport', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.drag(
      find.byKey(const Key('home.carousel')),
      const Offset(-600, 0),
    );
    await _settle(tester);

    expect(find.text('Par catégorie'), findsOneWidget);
    expect(find.text('Tout voir'), findsOneWidget);
    final logement = find.text('Logement');
    final courses = find.text('Courses');
    final restaurants = find.text('Restaurants');
    final transport = find.text('Transport');
    for (final f in [logement, courses, restaurants, transport]) {
      expect(f, findsOneWidget);
    }
    expect(_before(tester, logement, courses), isTrue);
    expect(_before(tester, courses, restaurants), isTrue);
    expect(_before(tester, restaurants, transport), isTrue);
  });

  testWidgets('À venir ce mois: Assurance auto −54,20 € on 30 Nov', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('À venir ce mois'), findsOneWidget);
    expect(find.text('Assurance auto'), findsOneWidget);
    expect(find.text('−54,20 €'), findsOneWidget);
    expect(find.textContaining('30 nov'), findsOneWidget);
  });

  testWidgets('Dernières opérations: source badges', (tester) async {
    await _pumpHome(tester);

    expect(find.text('Dernières opérations'), findsOneWidget);
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.text('Manuel'), findsNWidgets(3));
    expect(find.text('Rapproché'), findsNothing);
    expect(find.text('Banque'), findsNothing);
  });

  testWidgets('an expense added from the Add screen tops the latest '
      'operations and raises the total', (tester) async {
    await _pumpHome(tester);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dépense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('add.amount')), '12,50');
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compte'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Compte courant'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);

    // 2 042,57 + 12,50.
    expect(find.text('2 055,07 €'), findsOneWidget);
    expect(find.text(spentAll), findsNothing);
    final added = find.text('−12,50 €');
    expect(added, findsOneWidget);
    // Same day as the Boulangerie: the newest entry comes first.
    expect(_before(tester, added, find.text('Boulangerie')), isTrue);
  });
}
