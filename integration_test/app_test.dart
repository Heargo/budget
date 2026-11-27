import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app starts on the monthly spending screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: BudgetApp(locale: Locale('fr'))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });
}
