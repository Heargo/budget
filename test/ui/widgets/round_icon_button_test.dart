import 'package:budget/ui/theme/budget_theme.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:budget/ui/widgets/round_icon_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('RoundIconButton: 48 dp, tooltip, semantic button, tap', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: BudgetTheme.of(Palettes.pastel),
        home: Scaffold(
          body: Center(
            child: RoundIconButton(
              key: const Key('test.round'),
              icon: Icons.tune_rounded,
              color: const Color(0xFFFBE2C4),
              tooltip: 'Réglages',
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byKey(const Key('test.round')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(find.byTooltip('Réglages'), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Réglages')),
      matchesSemantics(isButton: true, hasTapAction: true),
    );

    await tester.tap(find.byKey(const Key('test.round')));
    expect(taps, 1);
    handle.dispose();
  });
}
