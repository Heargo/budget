import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:budget/ui/widgets/segmented_toggle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Comptes → modifier Compte joint → type Épargne → the savings '
      'badge appears on its card', (tester) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    const badge = Key('accounts.card.acc-joint.savings');
    expect(find.byKey(badge), findsNothing);

    await tester.tap(find.byKey(const Key('account.edit.acc-joint')));
    await tester.pumpAndSettle();
    final option = find.descendant(
      of: find.byType(SegmentedToggle),
      matching: find.text('Épargne'),
    );
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.byKey(badge), findsOneWidget);
  });
}
