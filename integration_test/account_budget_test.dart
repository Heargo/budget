import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/budget_fixtures.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Comptes → Budget → + sur Compte courant : 2 050 € et '
      '200 € non répartis', (tester) async {
    final db = await demoDatabase();
    await setAccountBudget(db, 'acc-current', 200000);
    await setAccountBudget(db, 'acc-joint', 60000);
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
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
    await tester.ensureVisible(find.byKey(const Key('accounts.budget')));
    await tester.tap(find.byKey(const Key('accounts.budget')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('150\u00a0€ non répartis'),
      ),
      findsOneWidget,
    );
    final inc = find.byKey(const Key('budget.account.acc-current.inc'));
    await tester.ensureVisible(inc);
    await tester.tap(inc);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('200\u00a0€ non répartis'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('budget.account.acc-current')),
        matching: find.text('2\u202f050\u00a0€'),
      ),
      findsOneWidget,
    );
  });
}
