import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/black_card.dart';
import '../../helpers/pump_app.dart';

/// WCAG contrast ratio of the text colour actually painted by [finder]
/// (own style merged over the inherited default style) on white.
double _contrastOnWhite(WidgetTester tester, Finder finder) {
  expect(finder, findsOneWidget);
  final text = tester.widget<Text>(finder);
  final style = DefaultTextStyle.of(tester.element(finder)).style
      .merge(text.style);
  final color = style.color!;
  final l = color.computeLuminance();
  return 1.05 / (l + 0.05);
}

void _expectReadable(WidgetTester tester, Finder finder) {
  expect(_contrastOnWhite(tester, finder), greaterThanOrEqualTo(4.5));
}

Future<void> _bigView(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Accounts: the total card is white with a readable label', (
    tester,
  ) async {
    await _bigView(tester);
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();

    expect(find.text('Total sur 3 comptes'), findsOneWidget);
    expect(blackCards(), findsNothing);
    _expectReadable(tester, find.text('Total sur 3 comptes'));
    _expectReadable(tester, find.text('11\u202f532,72\u00a0€'));
  });

  testWidgets('Sync: the header card is white with readable labels', (
    tester,
  ) async {
    await _bigView(tester);
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();

    expect(find.text('Rapprochées auto'), findsOneWidget);
    expect(blackCards(), findsNothing);
    _expectReadable(tester, find.text('Source : banque (Enable Banking)'));
    _expectReadable(tester, find.text('Rapprochées auto'));
    _expectReadable(tester, find.text('À vérifier'));
    _expectReadable(tester, find.text('Règles'));
  });

  testWidgets('Budget: the summary card is white with readable labels', (
    tester,
  ) async {
    await _bigView(tester);
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.budget')));
    await tester.tap(find.byKey(const Key('settings.budget')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('budget.summary')), findsOneWidget);
    expect(blackCards(), findsNothing);
    _expectReadable(tester, find.text('Budgets des comptes'));
    _expectReadable(tester, find.text('Budgets des catégories'));
  });

  test('DarkCard no longer exists in lib/', () {
    expect(File('lib/ui/widgets/dark_card.dart').existsSync(), isFalse);
    final users = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains('DarkCard'));
    expect(users, isEmpty);
  });
}
