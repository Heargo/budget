import 'package:budget/data/db/database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _openRepeatSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Répétition'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Répétition'));
  await tester.pumpAndSettle();
}

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

Finder _tooltipInSheet(String message) => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byTooltip(message),
);

Future<void> _tapInSheet(WidgetTester tester, String text) async {
  await tester.tap(_inSheet(text));
  await tester.pumpAndSettle();
}

Future<void> _tapTooltip(
  WidgetTester tester,
  String message, {
  int times = 1,
}) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(_tooltipInSheet(message));
    await tester.pumpAndSettle();
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the Répétition row opens a sheet with the 8 choices', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    expect(find.text('Une seule fois'), findsOneWidget);
    await tester.ensureVisible(find.text('Répétition'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Répétition'));
    await tester.pumpAndSettle();

    expect(_inSheet('Répétition'), findsOneWidget);
    for (final choice in [
      'Une seule fois',
      'Chaque semaine',
      'Toutes les 2 semaines',
      'Chaque mois',
      'Chaque trimestre',
      'Chaque semestre',
      'Chaque année',
      'Tous les X jours…',
    ]) {
      expect(_inSheet(choice), findsOneWidget, reason: choice);
    }
    expect(_inSheet('Valider'), findsOneWidget);
  });

  testWidgets('Tous les X starts at 10 jours with a − N + counter and units', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openRepeatSheet(tester);

    await _tapInSheet(tester, 'Tous les X jours…');

    expect(_inSheet('10'), findsOneWidget);
    expect(_inSheet('jours'), findsOneWidget);
    expect(_inSheet('semaines'), findsOneWidget);
    expect(_inSheet('mois'), findsOneWidget);
    expect(_inSheet('Tous les 10 jours'), findsOneWidget);

    await _tapTooltip(tester, 'Plus', times: 2);
    expect(_inSheet('12'), findsOneWidget);
    await _tapTooltip(tester, 'Moins');
    expect(_inSheet('11'), findsOneWidget);

    await _tapInSheet(tester, 'semaines');
    expect(_inSheet('Tous les 11 semaines'), findsOneWidget);
  });

  testWidgets('the Fin modes are Jamais, À une date and Après N fois', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openRepeatSheet(tester);
    await _tapInSheet(tester, 'Chaque mois');

    expect(_inSheet('Fin'), findsOneWidget);
    expect(_inSheet('Jamais'), findsOneWidget);
    expect(_inSheet('À une date'), findsOneWidget);
    expect(_inSheet('Après N fois'), findsOneWidget);
    expect(_tooltipInSheet('Une de plus'), findsNothing);
    expect(_tooltipInSheet('Un mois plus tard'), findsNothing);
  });

  testWidgets('À une date starts 12 months after today and moves by a month', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openRepeatSheet(tester);
    await _tapInSheet(tester, 'Chaque mois');

    await _tapInSheet(tester, 'À une date');
    expect(
      _inSheet('Chaque mois · jusqu\'au 27 nov. 2027 (13 fois)'),
      findsOneWidget,
    );

    await _tapTooltip(tester, 'Un mois plus tard');
    expect(
      _inSheet('Chaque mois · jusqu\'au 27 déc. 2027 (14 fois)'),
      findsOneWidget,
    );

    await _tapTooltip(tester, 'Un mois plus tôt', times: 2);
    expect(
      _inSheet('Chaque mois · jusqu\'au 27 oct. 2027 (12 fois)'),
      findsOneWidget,
    );
  });

  testWidgets('Après N fois starts at 12 and the summary follows the count', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openRepeatSheet(tester);
    await _tapInSheet(tester, 'Tous les X jours…');

    await _tapInSheet(tester, 'Après N fois');
    expect(
      _inSheet('Tous les 10 jours · 12 fois, dernière le 17 mars 2027'),
      findsOneWidget,
    );

    await _tapTooltip(tester, 'Une de moins', times: 9);
    expect(
      _inSheet('Tous les 10 jours · 3 fois, dernière le 17 déc. 2026'),
      findsOneWidget,
    );
    expect(_inSheet('Prochaines : 27 nov. · 7 déc. · 17 déc.'), findsOneWidget);

    await _tapTooltip(tester, 'Une de plus');
    expect(
      _inSheet('Tous les 10 jours · 4 fois, dernière le 27 déc. 2026'),
      findsOneWidget,
    );
  });

  testWidgets('Valider closes the sheet and the row shows the summary', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openRepeatSheet(tester);
    await _tapInSheet(tester, 'Tous les X jours…');
    await _tapInSheet(tester, 'Après N fois');
    await _tapTooltip(tester, 'Une de moins', times: 9);

    await _tapInSheet(tester, 'Valider');

    expect(find.byType(BottomSheet), findsNothing);
    expect(
      find.text('Tous les 10 jours · 3 fois, dernière le 17 déc. 2026'),
      findsOneWidget,
    );
    expect(find.text('Une seule fois'), findsNothing);
  });

  testWidgets('saving a monthly 9,99 writes today\'s entry and a scheduled '
      'payment starting on 27/12', (tester) async {
    final db = await pumpApp(tester);
    final txBefore = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.map((t) => t.id).toSet();
    final spBefore = (await tester.runAsync(
      () => db.select(db.scheduledPayments).get(),
    ))!.map((p) => p.id).toSet();
    await _openRepeatSheet(tester);
    await _tapInSheet(tester, 'Chaque mois');
    await _tapInSheet(tester, 'Valider');

    await tester.enterText(find.byKey(const Key('add.amount')), '9,99');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await _settle(tester);

    final transactions = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => !txBefore.contains(t.id)).toList();
    expect(transactions, hasLength(1));
    expect(transactions.single.amount, -999);
    expect(transactions.single.date, DateTime(2026, 11, 27));

    final payments = (await tester.runAsync(
      () => db.select(db.scheduledPayments).get(),
    ))!.where((p) => !spBefore.contains(p.id)).toList();
    expect(payments, hasLength(1));
    final ScheduledPaymentRow payment = payments.single;
    expect(payment.amount, -999);
    expect(payment.startDate, DateTime(2026, 12, 27));
    expect(payment.intervalN, 1);
    expect(payment.intervalUnit, 'month');
    expect(payment.endKind, 'never');
  });
}
