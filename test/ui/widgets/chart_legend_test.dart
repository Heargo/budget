import 'package:budget/ui/theme/budget_theme.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:budget/ui/widgets/chart_legend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, List<ChartLegendItem> items) =>
    tester.pumpWidget(
      MaterialApp(
        theme: BudgetTheme.of(Palettes.pastel),
        home: Scaffold(
          body: Center(child: ChartLegend(items: items)),
        ),
      ),
    );

void main() {
  const items = [
    ChartLegendItem(
      marker: ChartLegendMarker.solid,
      label: 'Ce mois',
      value: '2 043 €',
    ),
    ChartLegendItem(
      marker: ChartLegendMarker.dotted,
      label: 'Projection',
      value: '2 321 €',
    ),
    ChartLegendItem(marker: ChartLegendMarker.dashed, label: 'Budget'),
    ChartLegendItem(marker: ChartLegendMarker.square, label: 'Rentrée'),
    ChartLegendItem(marker: ChartLegendMarker.hatchedSquare, label: 'Prélè.'),
    ChartLegendItem(marker: ChartLegendMarker.circle, label: 'Point bas'),
  ];

  testWidgets('shows every label and value under the root key', (tester) async {
    await _pump(tester, items);

    final legend = find.byKey(const Key('chart.legend'));
    expect(legend, findsOneWidget);
    for (final t in [
      'Ce mois',
      '2 043 €',
      'Projection',
      '2 321 €',
      'Budget',
      'Rentrée',
      'Prélè.',
      'Point bas',
    ]) {
      expect(
        find.descendant(of: legend, matching: find.text(t)),
        findsOneWidget,
        reason: t,
      );
    }
  });

  testWidgets('labels and values are 11 pt, values semi-bold', (tester) async {
    await _pump(tester, items);

    final label = tester.widget<Text>(find.text('Ce mois'));
    final value = tester.widget<Text>(find.text('2 043 €'));
    expect(label.style?.fontSize, 11);
    expect(value.style?.fontSize, 11);
    expect(value.style?.fontWeight, FontWeight.w600);
    expect(
      value.style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('each item is read as "label, value"', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, items);

    expect(find.bySemanticsLabel('Ce mois, 2 043 €'), findsOneWidget);
    expect(find.bySemanticsLabel('Projection, 2 321 €'), findsOneWidget);
    // An item without a value is read as its label alone.
    expect(find.bySemanticsLabel('Budget'), findsOneWidget);
    handle.dispose();
  });
}
